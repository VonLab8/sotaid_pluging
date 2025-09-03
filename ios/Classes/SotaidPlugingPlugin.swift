import Flutter
import UIKit
import AVFoundation
import Photos

public class SotaidPlugingPlugin: NSObject, FlutterPlugin {
  public static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(name: "sotaid_pluging", binaryMessenger: registrar.messenger())
    let instance = SotaidPlugingPlugin()
    registrar.addMethodCallDelegate(instance, channel: channel)
  }

  public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "getPlatformVersion":
      result("iOS " + UIDevice.current.systemVersion)
    case "checkCameraPermission":
      result(checkCameraPermission())
    case "requestCameraPermission":
      requestCameraPermission(result: result)
    case "checkStoragePermission":
      result(checkStoragePermission())
    case "requestStoragePermission":
      requestStoragePermission(result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func checkCameraPermission() -> Bool {
    let status = AVCaptureDevice.authorizationStatus(for: .video)
    return status == .authorized
  }

  private func requestCameraPermission(result: @escaping FlutterResult) {
    AVCaptureDevice.requestAccess(for: .video) { granted in
      DispatchQueue.main.async {
        result(granted)
      }
    }
  }

  private func checkStoragePermission() -> Bool {
    let status = PHPhotoLibrary.authorizationStatus()
    return status == .authorized
  }

  private func requestStoragePermission(result: @escaping FlutterResult) {
    PHPhotoLibrary.requestAuthorization { status in
      DispatchQueue.main.async {
        result(status == .authorized)
      }
    }
  }
} 