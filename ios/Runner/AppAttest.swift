import DeviceCheck
import Flutter
import CryptoKit

/// Produces an Apple App Attest object for the signed-in account.
///
/// The Simulator and any build without the App Attest entitlement report
/// that attestation is unavailable. This channel never returns a substitute
/// proof, a device identifier, or a signup channel.
final class AppAttestChannel: NSObject {
  private let channel: FlutterMethodChannel

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "alsoor/app_attest",
      binaryMessenger: messenger
    )
    let instance = AppAttestChannel(channel: channel)
    channel.setMethodCallHandler(instance.handle)
  }

  private init(channel: FlutterMethodChannel) {
    self.channel = channel
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "isSupported":
      if #available(iOS 14.0, *) {
        result(DCAppAttestService.shared.isSupported)
      } else {
        result(false)
      }
    case "attest":
      attest(call.arguments, result: result)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func attest(_ arguments: Any?, result: @escaping FlutterResult) {
    guard #available(iOS 14.0, *), DCAppAttestService.shared.isSupported else {
      result(FlutterError(code: "attestation_unavailable", message: nil, details: nil))
      return
    }
    guard
      let values = arguments as? [String: Any],
      let challenge = values["challenge"] as? String,
      let challengeData = Data(hexEncoded: challenge)
    else {
      result(FlutterError(code: "attestation_unavailable", message: nil, details: nil))
      return
    }
    let hash = Data(SHA256.hash(data: challengeData))
    DCAppAttestService.shared.generateKey { keyId, error in
      guard let keyId, error == nil else {
        result(FlutterError(code: "attestation_unavailable", message: nil, details: nil))
        return
      }
      DCAppAttestService.shared.attestKey(keyId, clientDataHash: hash) { attestation, error in
        guard let attestation, error == nil else {
          result(FlutterError(code: "attestation_unavailable", message: nil, details: nil))
          return
        }
        result([
          "keyId": keyId,
          "attestation": attestation.base64EncodedString(),
        ])
      }
    }
  }
}

private extension Data {
  init?(hexEncoded value: String) {
    let text = value.trimmingCharacters(in: .whitespacesAndNewlines)
    guard text.count == 64, text.count.isMultiple(of: 2) else { return nil }
    var data = Data(capacity: text.count / 2)
    var index = text.startIndex
    while index < text.endIndex {
      let next = text.index(index, offsetBy: 2)
      guard let byte = UInt8(text[index..<next], radix: 16) else { return nil }
      data.append(byte)
      index = next
    }
    self = data
  }
}
