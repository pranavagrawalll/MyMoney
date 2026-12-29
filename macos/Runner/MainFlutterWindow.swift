import AVFoundation
import Cocoa
import CoreLocation
import FlutterMacOS
import PDFKit
import UniformTypeIdentifiers
import UserNotifications
import Vision

class MainFlutterWindow: NSWindow, CLLocationManagerDelegate {
  private var locationManager: CLLocationManager?
  private var pendingLocationResult: FlutterResult?

  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerNativeFileDialogChannel(controller: flutterViewController)
    registerOcrAndPermissionsChannels(controller: flutterViewController)

    super.awakeFromNib()
  }

  private func registerOcrAndPermissionsChannels(controller: FlutterViewController) {
    let messenger = controller.engine.binaryMessenger

    // Apple Vision OCR bridge for macOS
    let ocrChannel = FlutterMethodChannel(name: "mymoney/ocr", binaryMessenger: messenger)
    ocrChannel.setMethodCallHandler { call, result in
      guard call.method == "recognizeText",
            let args = call.arguments as? [String: Any],
            let typedBytes = args["bytes"] as? FlutterStandardTypedData,
            let nsImage = NSImage(data: typedBytes.data),
            let cgImage = nsImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
        result(FlutterError(code: "INVALID_IMAGE", message: "Could not decode receipt image.", details: nil))
        return
      }
      DispatchQueue.global(qos: .userInitiated).async {
        let request = VNRecognizeTextRequest { req, error in
          if let error = error {
            DispatchQueue.main.async {
              result(FlutterError(code: "OCR_FAILED", message: error.localizedDescription, details: nil))
            }
            return
          }
          let lines = (req.results as? [VNRecognizedTextObservation] ?? [])
            .compactMap { $0.topCandidates(1).first?.string }
          DispatchQueue.main.async {
            result(lines.joined(separator: "\n"))
          }
        }
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
          try handler.perform([request])
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "OCR_EXCEPTION", message: error.localizedDescription, details: nil))
          }
        }
      }
    }

    // PDFKit + Apple Vision OCR bridge for scanned / image-backed PDFs.
    // Supports per-page OCR (`getPdfPageCount` / `recognizePdfPage`) for smooth
    // progress updates and cancellation, plus legacy full-doc `recognizePdfText`.
    let extractPageText: (PDFDocument, Int) -> String = { pdfDoc, pageIndex in
      guard let page = pdfDoc.page(at: pageIndex) else { return "" }
      let nativeText = page.string?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
      // Skip expensive Vision OCR when the page already carries rich selectable text.
      if nativeText.count >= 120 {
        return nativeText
      }
      var ocrLines: [String] = []
      autoreleasepool {
        let mediaBox = page.bounds(for: .mediaBox)
        let maxDim = max(mediaBox.width, mediaBox.height, 1.0)
        let scale = min(max(1800.0 / maxDim, 1.25), 2.5)
        let width = max(Int((mediaBox.width * scale).rounded()), 1)
        let height = max(Int((mediaBox.height * scale).rounded()), 1)

        guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
              let ctx = CGContext(
                data: nil,
                width: width,
                height: height,
                bitsPerComponent: 8,
                bytesPerRow: 0,
                space: colorSpace,
                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
              ) else {
          return
        }

        // Fill crisp white background so transparent/scanned layers remain legible.
        ctx.setFillColor(NSColor.white.cgColor)
        ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
        ctx.saveGState()
        ctx.scaleBy(x: scale, y: scale)
        page.draw(with: .mediaBox, to: ctx)
        ctx.restoreGState()

        guard let cgImage = ctx.makeImage() else { return }

        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false
        request.recognitionLanguages = ["en-IN", "en-US"]
        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        do {
          try handler.perform([request])
          let observations = (request.results ?? []).compactMap { obs -> (box: CGRect, text: String)? in
            guard let text = obs.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines),
                  !text.isEmpty else {
              return nil
            }
            return (obs.boundingBox, text)
          }
          // Cluster observations by vertical midline (top-to-bottom in normalized Vision coords)
          // and sort each horizontal band left-to-right to preserve bank statement table rows.
          let sorted = observations.sorted { a, b in
            let ay = a.box.midY
            let by = b.box.midY
            if abs(ay - by) > 0.012 {
              return ay > by
            }
            return a.box.minX < b.box.minX
          }
          var bands: [[(box: CGRect, text: String)]] = []
          for obs in sorted {
            if let lastBand = bands.last,
               let ref = lastBand.first,
               abs(obs.box.midY - ref.box.midY) <= 0.012 {
              bands[bands.count - 1].append(obs)
            } else {
              bands.append([obs])
            }
          }
          for band in bands {
            let row = band.sorted { $0.box.minX < $1.box.minX }
              .map { $0.text }
              .joined(separator: " ")
            if !row.isEmpty {
              ocrLines.append(row)
            }
          }
        } catch {
          return
        }
      }
      let ocrJoined = ocrLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
      return ocrJoined.count >= nativeText.count ? ocrJoined : nativeText
    }

    let pdfOcrHandler: FlutterMethodCallHandler = { call, result in
      guard let args = call.arguments as? [String: Any],
            let typedBytes = args["bytes"] as? FlutterStandardTypedData else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch call.method {
      case "getPdfPageCount":
        DispatchQueue.global(qos: .userInitiated).async {
          let count = PDFDocument(data: typedBytes.data)?.pageCount ?? 0
          DispatchQueue.main.async { result(min(count, 40)) }
        }
      case "recognizePdfPage":
        let pageIndex = (args["pageIndex"] as? Int) ?? 0
        DispatchQueue.global(qos: .userInitiated).async {
          guard let pdfDoc = PDFDocument(data: typedBytes.data),
                pageIndex >= 0,
                pageIndex < pdfDoc.pageCount else {
            DispatchQueue.main.async { result(nil) }
            return
          }
          let text = extractPageText(pdfDoc, pageIndex)
          DispatchQueue.main.async { result(text.isEmpty ? nil : text) }
        }
      case "recognizePdfText":
        DispatchQueue.global(qos: .userInitiated).async {
          guard let pdfDoc = PDFDocument(data: typedBytes.data), pdfDoc.pageCount > 0 else {
            DispatchQueue.main.async { result(nil) }
            return
          }
          let maxPages = min(pdfDoc.pageCount, 40)
          var outputLines: [String] = []
          for pageIndex in 0..<maxPages {
            let text = extractPageText(pdfDoc, pageIndex)
            if !text.isEmpty {
              outputLines.append(text)
            }
          }
          let output = outputLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
          DispatchQueue.main.async {
            result(output.isEmpty ? nil : output)
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    let billOcrChannel = FlutterMethodChannel(name: "mymoney/bill_ocr", binaryMessenger: messenger)
    billOcrChannel.setMethodCallHandler(pdfOcrHandler)

    // Runtime permissions bridge (macOS: Notifications, Camera, Location only)
    let permChannel = FlutterMethodChannel(name: "mymoney/permissions", binaryMessenger: messenger)
    permChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "request",
            let args = call.arguments as? [String: Any],
            let name = args["permission"] as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      switch name {
      case "notifications":
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in
          DispatchQueue.main.async { result(granted) }
        }
      case "camera":
        AVCaptureDevice.requestAccess(for: .video) { granted in
          DispatchQueue.main.async { result(granted) }
        }
      case "location":
        let mgr = self?.locationManager ?? CLLocationManager()
        self?.locationManager = mgr
        mgr.delegate = self
        let status = mgr.authorizationStatus
        if status == .authorizedAlways || status == .authorized {
          result(true)
        } else if status == .notDetermined {
          self?.pendingLocationResult = result
          mgr.requestWhenInUseAuthorization()
        } else {
          result(false)
        }
      default:
        result(false)
      }
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard let pending = pendingLocationResult else { return }
    let status = manager.authorizationStatus
    if status != .notDetermined {
      pending(status == .authorizedAlways || status == .authorized)
      pendingLocationResult = nil
    }
  }

  private func registerNativeFileDialogChannel(controller: FlutterViewController) {
    let channel = FlutterMethodChannel(
      name: "mymoney/native_file_dialog",
      binaryMessenger: controller.engine.binaryMessenger
    )
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "pickStatementFile":
        self?.handlePickStatementFile(result: result)
      case "savePdfFile":
        let args = call.arguments as? [String: Any]
        self?.handleSavePdfFile(args: args, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func handlePickStatementFile(result: @escaping FlutterResult) {
    DispatchQueue.main.async {
      NSApp.activate(ignoringOtherApps: true)
      let panel = NSOpenPanel()
      panel.title = "Select Bank or PhonePe Statement (PDF, Excel, CSV)"
      panel.message = "Choose a .pdf, .xlsx, .xls, or .csv statement file"
      panel.canChooseFiles = true
      panel.canChooseDirectories = false
      panel.allowsMultipleSelection = false
      panel.resolvesAliases = true
      panel.treatsFilePackagesAsDirectories = false
      panel.showsHiddenFiles = false
      if let downloads = FileManager.default.urls(
        for: .downloadsDirectory,
        in: .userDomainMask
      ).first {
        panel.directoryURL = downloads
      }

      // Present as an independent modal dialog instead of a window sheet so
      // Powerbox never deadlocks on the Metal Flutter view.
      panel.begin { response in
        guard response == .OK, let url = panel.url else {
          result(nil)
          return
        }
        DispatchQueue.global(qos: .userInitiated).async {
          let scoped = url.startAccessingSecurityScopedResource()
          defer {
            if scoped {
              url.stopAccessingSecurityScopedResource()
            }
          }
          do {
            let attributes = try FileManager.default.attributesOfItem(
              atPath: url.path
            )
            if let fileSize = attributes[.size] as? NSNumber,
               fileSize.int64Value > 20 * 1024 * 1024 {
              DispatchQueue.main.async {
                result(
                  FlutterError(
                    code: "FILE_TOO_LARGE",
                    message: "Statement file must be 20 MB or smaller.",
                    details: nil
                  )
                )
              }
              return
            }
            let data = try Data(contentsOf: url)
            DispatchQueue.main.async {
              result([
                "name": url.lastPathComponent,
                "path": url.path,
                "bytes": FlutterStandardTypedData(bytes: data),
              ])
            }
          } catch {
            DispatchQueue.main.async {
              result(
                FlutterError(
                  code: "READ_FAILED",
                  message: "Could not read file: \(error.localizedDescription)",
                  details: nil
                )
              )
            }
          }
        }
      }
    }
  }

  private func handleSavePdfFile(
    args: [String: Any]?,
    result: @escaping FlutterResult
  ) {
    let fileName = (args?["fileName"] as? String) ?? "statement_analysis.pdf"
    guard let typedBytes = args?["bytes"] as? FlutterStandardTypedData else {
      result(
        FlutterError(
          code: "INVALID_ARGS",
          message: "Missing PDF bytes to save.",
          details: nil
        )
      )
      return
    }
    DispatchQueue.main.async {
      NSApp.activate(ignoringOtherApps: true)
      let panel = NSSavePanel()
      panel.title = "Save Statement Analysis Report"
      panel.nameFieldStringValue = fileName
      panel.canCreateDirectories = true
      if #available(macOS 11.0, *) {
        panel.allowedContentTypes = [.pdf]
      } else {
        panel.allowedFileTypes = ["pdf"]
      }
      if let downloads = FileManager.default.urls(
        for: .downloadsDirectory,
        in: .userDomainMask
      ).first {
        panel.directoryURL = downloads
      }

      panel.begin { response in
        guard response == .OK, let url = panel.url else {
          result(nil)
          return
        }
        let scoped = url.startAccessingSecurityScopedResource()
        defer {
          if scoped {
            url.stopAccessingSecurityScopedResource()
          }
        }
        do {
          try typedBytes.data.write(to: url, options: .atomic)
          result(url.path)
        } catch {
          result(
            FlutterError(
              code: "WRITE_FAILED",
              message: "Could not save PDF: \(error.localizedDescription)",
              details: nil
            )
          )
        }
      }
    }
  }
}
