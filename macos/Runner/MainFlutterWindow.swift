import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)
    registerNativeFileDialogChannel(controller: flutterViewController)

    super.awakeFromNib()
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
