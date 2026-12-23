import AVFoundation
import CoreLocation
import Flutter
import UIKit
import UserNotifications
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, CLLocationManagerDelegate {
  private var locationManager: CLLocationManager?
  private var pendingLocationResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let messenger = engineBridge.applicationRegistrar.messenger()

    // On-device Apple Vision OCR bridge
    let ocrChannel = FlutterMethodChannel(name: "mymoney/ocr", binaryMessenger: messenger)
    ocrChannel.setMethodCallHandler { call, result in
      guard call.method == "recognizeText",
            let args = call.arguments as? [String: Any],
            let typedBytes = args["bytes"] as? FlutterStandardTypedData,
            let image = UIImage(data: typedBytes.data),
            let cgImage = image.cgImage else {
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

    // Runtime permissions bridge (iOS: Notifications, Camera, Location only — NO SMS/Overlay)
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
        if status == .authorizedWhenInUse || status == .authorizedAlways {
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
      pending(status == .authorizedWhenInUse || status == .authorizedAlways)
      pendingLocationResult = nil
    }
  }
}
