import AVFoundation
import Cocoa
import CoreLocation
import FlutterMacOS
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
      panel.message = "Choose a .pdf, .xlsx, or .csv statement file"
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
