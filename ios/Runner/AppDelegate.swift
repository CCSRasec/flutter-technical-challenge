import Flutter
import LocalAuthentication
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

    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "DeviceSecurity") else {
      return
    }
    let channel = FlutterMethodChannel(
      name: "br.com.desafio.extrato/device_security",
      binaryMessenger: registrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "isDeviceSecure":
        // Código do aparelho, Face ID ou Touch ID configurados.
        result(LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: nil))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}
