import Flutter
import Photos
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "AvatarGeneratorChannels") {
      registerGalleryChannel(messenger: registrar.messenger())
    }
  }

  /// Answers `saveImage` on the app's gallery channel (see
  /// lib/app/export/file_saver_native.dart): adds the image in `bytes` (a
  /// PNG, or an animated GIF, which Photos keeps animated) to Photos, asking
  /// for add-only access the first time.
  private func registerGalleryChannel(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.psbskb.avatargenerator/gallery", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "saveImage" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let arguments = call.arguments as? [String: Any],
        let bytes = arguments["bytes"] as? FlutterStandardTypedData
      else {
        result(
          FlutterError(code: "BAD_ARGS", message: "saveImage needs bytes and a name.", details: nil))
        return
      }
      PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
        guard status == .authorized || status == .limited else {
          DispatchQueue.main.async {
            result(
              FlutterError(
                code: "PERMISSION_DENIED",
                message: "Allow Avatar Generator to add photos in Settings to save avatars.",
                details: nil))
          }
          return
        }
        PHPhotoLibrary.shared().performChanges({
          PHAssetCreationRequest.forAsset().addResource(with: .photo, data: bytes.data, options: nil)
        }) { saved, error in
          DispatchQueue.main.async {
            if saved {
              result("Photos")
            } else {
              result(
                FlutterError(
                  code: "SAVE_FAILED",
                  message: error?.localizedDescription ?? "Could not save the image.",
                  details: nil))
            }
          }
        }
      }
    }
  }
}
