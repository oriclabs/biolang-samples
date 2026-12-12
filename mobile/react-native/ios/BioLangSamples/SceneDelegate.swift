import React
import React_RCTAppDelegate
import ReactAppDependencyProvider
import UIKit

class SceneDelegate: RCTDefaultReactNativeFactoryDelegate, UIWindowSceneDelegate {
  var window: UIWindow?
  var reactNativeFactory: RCTReactNativeFactory?

  func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    guard let windowScene = scene as? UIWindowScene else {
      return
    }

    dependencyProvider = RCTAppDependencyProvider()
    reactNativeFactory = RCTReactNativeFactory(delegate: self)
    window = UIWindow(windowScene: windowScene)

    #if DEBUG
    let devMenuConfiguration = RCTDevMenuConfiguration(
      devMenuEnabled: true,
      shakeGestureEnabled: true,
      keyboardShortcutsEnabled: true
    )
    reactNativeFactory?.devMenuConfiguration = devMenuConfiguration
    #endif

    reactNativeFactory?.startReactNative(
      withModuleName: "BioLangSamples",
      in: window,
      initialProperties: launchProps(),
      connectionOptions: connectionOptions
    )
  }

  // App.tsx's props (LaunchProps in src/runner.ts): where files can go, the
  // ABI, and whether the app was started to run everything by itself:
  // xcrun simctl launch booted dev.biolang.rnsamples --autorun
  private func launchProps() -> [String: Any] {
    #if arch(arm64)
    let machine = "arm64"
    #else
    let machine = "x86_64"
    #endif
    #if targetEnvironment(simulator)
    let abi = machine + " simulator"
    #else
    let abi = machine
    #endif
    let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
    return [
      "cacheDir": caches.path,
      "resultsDir": caches.appendingPathComponent("biolang_samples").path,
      "abi": abi,
      "autorun": ProcessInfo.processInfo.arguments.contains("--autorun"),
    ]
  }

  func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    RCTLinkingManager.scene(scene, openURLContexts: URLContexts)
  }

  func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
    RCTLinkingManager.scene(scene, continue: userActivity)
  }

  override func bundleURL() -> URL? {
    #if DEBUG
    RCTBundleURLProvider.sharedSettings().jsBundleURL(forBundleRoot: "index")
    #else
    Bundle.main.url(forResource: "main", withExtension: "jsbundle")
    #endif
  }
}
