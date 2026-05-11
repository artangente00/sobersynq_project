import UIKit
import Flutter
import FBSDKCoreKit
import WatchConnectivity
import AVFoundation
import SwiftUI
import FamilyControls
import ManagedSettings

@main
@objc class AppDelegate: FlutterAppDelegate, WCSessionDelegate {

  private var heartChannel: FlutterMethodChannel?
  private var audioSessionChannel: FlutterMethodChannel?
  private var safeGuardChannel: FlutterMethodChannel?
  private var safeGuardManager: AnyObject?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    ApplicationDelegate.shared.application(
      application,
      didFinishLaunchingWithOptions: launchOptions
    )
    GeneratedPluginRegistrant.register(with: self)

    // Set up Flutter MethodChannel for heart events
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "soberSynq/heart",
        binaryMessenger: controller.binaryMessenger
      )
      self.heartChannel = channel
    }

    // Set up WatchConnectivity
    if WCSession.isSupported() {
      let session = WCSession.default
      session.delegate = self
      session.activate()
    }

    // SafeGuard iOS channel implementation.
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "soberSynq/safeguard_ios",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(false)
          return
        }

        switch call.method {
        case "requestAuthorization":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            manager.requestAuthorization(result: result)
          } else {
            result(false)
          }

        case "isAuthorized":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            result(manager.isAuthorized())
          } else {
            result(false)
          }

        case "presentPicker":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            manager.presentPicker(from: controller, result: result)
          } else {
            result(self.openSafeGuardSystemSettings())
          }

        case "openSystemSettings":
          result(self.openSafeGuardSystemSettings())

        case "hasSelection":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            result(manager.hasSelection())
          } else {
            result(false)
          }

        case "selectionStatus":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            result(manager.selectionStatus())
          } else {
            result([
              "apps": false,
              "categories": false,
              "webDomains": false,
            ])
          }

        case "apply":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            let args = call.arguments as? [String: Any] ?? [:]
            manager.apply(args: args, result: result)
          } else {
            result(false)
          }

        case "clear":
          if #available(iOS 16.0, *), let manager = self.safeGuardManagerIfReady() {
            manager.clear()
            result(true)
          } else {
            result(false)
          }

        default:
          result(FlutterMethodNotImplemented)
        }
      }
      self.safeGuardChannel = channel
    }

    // Audio session channel for Celion voice sessions.
    if let controller = window?.rootViewController as? FlutterViewController {
      let audioChannel = FlutterMethodChannel(
        name: "soberSynq/audioSession",
        binaryMessenger: controller.binaryMessenger
      )
      audioChannel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else {
          result(FlutterError(code: "DEALLOCATED", message: nil, details: nil))
          return
        }
        switch call.method {
        case "setVoiceChat":
          let args = call.arguments as? [String: Any]
          let enabled = args?["enabled"] as? Bool ?? false
          self.configureVoiceChatAudioSession(enabled: enabled, result: result)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
      self.audioSessionChannel = audioChannel
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    let handledByFacebook = ApplicationDelegate.shared.application(
      app,
      open: url,
      options: options
    )
    let handledByFlutter = super.application(app, open: url, options: options)
    return handledByFacebook || handledByFlutter
  }

  @available(iOS 16.0, *)
  private func safeGuardManagerIfReady() -> SafeGuardIosManager? {
    if let existing = safeGuardManager as? SafeGuardIosManager {
      return existing
    }
    let created = SafeGuardIosManager()
    safeGuardManager = created
    return created
  }

  private func openSafeGuardSystemSettings() -> Bool {
    // iOS does not expose a public deep-link directly into Screen Time controls.
    // Open this app's Settings page as a reliable fallback.
    guard let url = URL(string: UIApplication.openSettingsURLString) else {
      return false
    }
    if UIApplication.shared.canOpenURL(url) {
      UIApplication.shared.open(url, options: [:], completionHandler: nil)
      return true
    }
    return false
  }

  private func configureVoiceChatAudioSession(enabled: Bool, result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    do {
      if enabled {
        // Use .default mode — .videoChat/.voiceChat inserts a VoiceProcessingIO
        // audio unit that is incompatible with AVAudioEngine's graph and causes
        // silent playback. Celion handles echo via half-duplex in Dart instead.
        try session.setCategory(.playAndRecord, options: [
          .defaultToSpeaker,
          .allowBluetooth,
          .allowBluetoothA2DP
        ])
        try session.setActive(true, options: [])
        // Ensure we actually route to speaker (some devices still pick receiver).
        try session.overrideOutputAudioPort(.speaker)
      } else {
        // Reset speaker override first so other audio (e.g. Gratitude TTS) is
        // not affected by a stale port override.
        try session.overrideOutputAudioPort(.none)
        try session.setCategory(.playAndRecord, options: [
          .defaultToSpeaker,
          .allowBluetooth,
          .allowBluetoothA2DP
        ])
        try session.setActive(true, options: [])
      }
      result(true)
    } catch {
      result(FlutterError(
        code: "AUDIO_SESSION_ERROR",
        message: "Failed to configure AVAudioSession",
        details: "\(error)"
      ))
    }
  }

  // MARK: - WCSessionDelegate

  func session(
    _ session: WCSession,
    activationDidCompleteWith activationState: WCSessionActivationState,
    error: Error?
  ) {
    print("iOS: WCSession activationDidCompleteWith state=\(activationState.rawValue), error=\(String(describing: error))")
  }

  func sessionDidBecomeInactive(_ session: WCSession) {
    // Not needed for most cases, but required by protocol
  }

  func sessionDidDeactivate(_ session: WCSession) {
    // Reactivate after deactivation
    WCSession.default.activate()
  }

  func session(_ session: WCSession, didReceiveMessage message: [String : Any]) {
    // Forward messages from the watch into Flutter
    DispatchQueue.main.async { [weak self] in
      guard let channel = self?.heartChannel else { return }

      if let type = message["type"] as? String {
        switch type {
        case "update":
          channel.invokeMethod("heartUpdate", arguments: message)
        case "alert":
          channel.invokeMethod("heartAlert", arguments: message)
        default:
          break
        }
      }
    }
  }
}

@available(iOS 16.0, *)
private final class SafeGuardIosManager {
  private let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("safeguard"))
  private let selectionDefaultsKey = "safeguard_ios_family_activity_selection_v1"
  private var pickerResult: FlutterResult?
  private weak var pickerHost: UIViewController?

  func requestAuthorization(result: @escaping FlutterResult) {
#if targetEnvironment(simulator)
    result(false)
    return
#else
    Task {
      do {
        try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
        result(true)
      } catch {
        result(
          FlutterError(
            code: "SAFEGUARD_AUTH_FAILED",
            message: "Screen Time authorization failed.",
            details: "\(error)"
          )
        )
      }
    }
#endif
  }

  func isAuthorized() -> Bool {
    AuthorizationCenter.shared.authorizationStatus == .approved
  }

  func presentPicker(from presenter: UIViewController, result: @escaping FlutterResult) {
#if targetEnvironment(simulator)
    result(false)
    return
#else
    guard isAuthorized() else {
      result(false)
      return
    }

    if pickerHost != nil {
      result(true)
      return
    }

    pickerResult = result
    let pickerView = SafeGuardFamilyPickerView(
      initialSelection: loadSelection(),
      onDone: { [weak self] selection in
        self?.saveSelection(selection)
        self?.dismissPickerAndComplete(success: true)
      },
      onCancel: { [weak self] in
        self?.dismissPickerAndComplete(success: false)
      }
    )
    let host = UIHostingController(rootView: pickerView)
    host.modalPresentationStyle = .fullScreen
    pickerHost = host
    DispatchQueue.main.async {
      let topPresenter = Self.topViewController(from: presenter) ?? presenter
      topPresenter.present(host, animated: true)
    }
#endif
  }

  func hasSelection() -> Bool {
    let s = loadSelection()
    return !s.applicationTokens.isEmpty || !s.categoryTokens.isEmpty || !s.webDomainTokens.isEmpty
  }

  func selectionStatus() -> [String: Bool] {
    let s = loadSelection()
    return [
      "apps": !s.applicationTokens.isEmpty,
      "categories": !s.categoryTokens.isEmpty,
      "webDomains": !s.webDomainTokens.isEmpty,
    ]
  }

  func apply(args: [String: Any], result: @escaping FlutterResult) {
#if targetEnvironment(simulator)
    result(false)
    return
#else
    let enabled = (args["enabled"] as? Bool) ?? false
    let applyApps = (args["applyApps"] as? Bool) ?? false
    let applyCategories = (args["applyCategories"] as? Bool) ?? false
    let applyWebDomains = (args["applyWebDomains"] as? Bool) ?? false

    if !enabled {
      clear()
      result(true)
      return
    }

    let selection = loadSelection()
    store.shield.applications = applyApps ? selection.applicationTokens : nil
    store.shield.applicationCategories = applyCategories && !selection.categoryTokens.isEmpty
      ? .specific(selection.categoryTokens)
      : nil
    store.shield.webDomains = applyWebDomains ? selection.webDomainTokens : nil
    store.shield.webDomainCategories = nil
    result(true)
#endif
  }

  func clear() {
    store.shield.applications = nil
    store.shield.applicationCategories = nil
    store.shield.webDomains = nil
    store.shield.webDomainCategories = nil
  }

  private func dismissPickerAndComplete(success: Bool) {
    DispatchQueue.main.async {
      if let host = self.pickerHost {
        host.dismiss(animated: true)
      }
      self.pickerHost = nil
      self.pickerResult?(success)
      self.pickerResult = nil
    }
  }

  private func saveSelection(_ selection: FamilyActivitySelection) {
    do {
      let data = try PropertyListEncoder().encode(selection)
      UserDefaults.standard.set(data, forKey: selectionDefaultsKey)
    } catch {}
  }

  private func loadSelection() -> FamilyActivitySelection {
    guard
      let data = UserDefaults.standard.data(forKey: selectionDefaultsKey),
      let selection = try? PropertyListDecoder().decode(FamilyActivitySelection.self, from: data)
    else {
      return FamilyActivitySelection()
    }
    return selection
  }

  private static func topViewController(from root: UIViewController?) -> UIViewController? {
    guard let root else { return nil }
    var top = root
    while let presented = top.presentedViewController {
      top = presented
    }
    return top
  }
}

@available(iOS 16.0, *)
private struct SafeGuardFamilyPickerView: View {
  @State private var selection: FamilyActivitySelection
  let onDone: (FamilyActivitySelection) -> Void
  let onCancel: () -> Void

  init(
    initialSelection: FamilyActivitySelection,
    onDone: @escaping (FamilyActivitySelection) -> Void,
    onCancel: @escaping () -> Void
  ) {
    _selection = State(initialValue: initialSelection)
    self.onDone = onDone
    self.onCancel = onCancel
  }

  var body: some View {
    NavigationStack {
      FamilyActivityPicker(selection: $selection)
        .navigationTitle("Select to Block")
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") {
              onCancel()
            }
          }
          ToolbarItem(placement: .confirmationAction) {
            Button("Done") {
              onDone(selection)
            }
          }
        }
    }
  }
}
