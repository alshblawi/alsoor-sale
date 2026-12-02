import AVFoundation
import Flutter
import ImageIO
import Photos
import PhotosUI
import UIKit
import UniformTypeIdentifiers

/// Copies Add Ad photos and videos without image_picker's abstract-type load.
///
/// `loadDataRepresentation(public.image)` and `loadFileRepresentation(public.movie)`
/// fail on iOS with "Cannot load representation of type public.image/public.movie".
/// This picker asks for the concrete type (HEIC, JPEG, PNG, MPEG-4, QuickTime)
/// and copies that file before the system deletes the temporary URL.
final class ListingImagePicker: NSObject, UIImagePickerControllerDelegate,
  UINavigationControllerDelegate, UIAdaptivePresentationControllerDelegate
{
  private var channel: FlutterMethodChannel?
  private var pendingResult: FlutterResult?
  private var returnsList = false
  private var pickingVideo = false
  private var loading = false
  /// True while a dismiss animation owns the Flutter reply.
  private var delivering = false
  /// Camera recording stops at this many seconds. Gallery clips are checked again in Dart.
  private var listingVideoSeconds: TimeInterval = 30

  private static let maxBytes = 8_388_608

  /// Recording stops at 30 seconds even if a caller asks for longer.
  private static func listingVideoLimit(_ arguments: Any?) -> TimeInterval {
    let args = arguments as? [String: Any]
    let requested = args?["maxDuration"] as? Int ?? 30
    return TimeInterval(max(1, min(requested, 30)))
  }
  private static let imageTypes = [
    "public.heic", "public.heif", "public.jpeg", "public.png", "public.webp",
    "com.compuserve.gif", "public.tiff", "com.microsoft.bmp",
    "public.jpeg-2000", "public.avif", "com.microsoft.ico",
  ]
  private static let videoTypes = [
    "public.mpeg-4", "com.apple.quicktime-movie", "public.mp4",
    "public.3gpp", "public.3gpp2", "public.avi", "org.webmproject.webm",
  ]
  private static let heicBrands: Set<String> = [
    "heic", "heix", "hevc", "hevx", "heim", "heis", "avci", "mif1", "msf1",
    "heif",
  ]
  /// Abstract identifiers make `loadFileRepresentation` raise an NSException.
  private static let abstractTypes: Set<String> = [
    "public.image", "public.movie", "public.content", "public.data", "public.item",
  ]

  func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "forsale/listing_images",
      binaryMessenger: messenger
    )
    self.channel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(Self.failure("invalid_image", "Picker was released.", details: nil))
        return
      }
      self.log("method \(call.method) args=\(String(describing: call.arguments))")
      switch call.method {
      case "pickGallery":
        let args = call.arguments as? [String: Any]
        let limit = args?["limit"] as? Int ?? 1
        self.pickGallery(limit: limit, result: result)
      case "pickCamera":
        self.pickCamera(result: result)
      case "pickGalleryVideo":
        self.listingVideoSeconds = Self.listingVideoLimit(call.arguments)
        self.pickGalleryVideo(result: result)
      case "pickCameraVideo":
        self.listingVideoSeconds = Self.listingVideoLimit(call.arguments)
        self.pickCameraVideo(result: result)
      case "previewJpeg":
        self.previewJpeg(call.arguments, result: result)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// JPEG preview for a stored HEIC photo. The original file is not written.
  private func previewJpeg(_ arguments: Any?, result: @escaping FlutterResult) {
    let args = arguments as? [String: Any]
    let data: Data?
    if let typed = args?["bytes"] as? FlutterStandardTypedData {
      data = typed.data
    } else if let raw = args?["bytes"] as? Data {
      data = raw
    } else {
      data = nil
    }
    let requested = args?["maxEdge"] as? Int ?? 1600
    let maxEdge = max(1, min(requested, 1600))
    guard let data, !data.isEmpty else {
      result(Self.failure("invalid_image", "Missing photo bytes.", details: nil))
      return
    }
    DispatchQueue.global(qos: .userInitiated).async {
      do {
        let jpeg = try Self.jpegPreview(data, maxEdge: maxEdge)
        DispatchQueue.main.async {
          result(FlutterStandardTypedData(bytes: jpeg))
        }
      } catch {
        DispatchQueue.main.async {
          result(
            Self.failure(
              "invalid_image",
              "Could not decode image data.",
              details: Self.describe(error)
            )
          )
        }
      }
    }
  }

  private static func jpegPreview(_ data: Data, maxEdge: Int) throws -> Data {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
      throw PickerFailure.undecodable
    }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: maxEdge,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    guard
      let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else {
      throw PickerFailure.undecodable
    }
    guard let jpeg = UIImage(cgImage: cg).jpegData(compressionQuality: 0.82) else {
      throw PickerFailure.undecodable
    }
    return jpeg
  }

  private func pickGallery(limit: Int, result: @escaping FlutterResult) {
    guard begin(result) else { return }
    returnsList = true
    pickingVideo = false
    if #available(iOS 14, *) {
      presentPhotoPicker(limit: max(1, limit), video: false)
    } else {
      presentLegacyLibrary()
    }
  }

  private func pickGalleryVideo(result: @escaping FlutterResult) {
    guard begin(result) else { return }
    returnsList = false
    pickingVideo = true
    if #available(iOS 14, *) {
      presentPhotoPicker(limit: 1, video: true)
    } else {
      presentLegacyVideo()
    }
  }

  private func pickCamera(result: @escaping FlutterResult) {
    guard begin(result) else { return }
    returnsList = false
    pickingVideo = false
    requestCamera { self.presentCapture(video: false) }
  }

  private func pickCameraVideo(result: @escaping FlutterResult) {
    guard begin(result) else { return }
    returnsList = false
    pickingVideo = true
    requestCamera {
      self.requestMicrophone {
        self.presentCapture(video: true)
      }
    }
  }

  private func requestCamera(granted: @escaping () -> Void) {
    guard UIImagePickerController.isSourceTypeAvailable(.camera) else {
      finish(Self.failure("camera_access_restricted", "Camera not available.", details: nil))
      return
    }
    switch AVCaptureDevice.authorizationStatus(for: .video) {
    case .authorized:
      granted()
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .video) { allowed in
        self.onMain {
          if allowed {
            granted()
          } else {
            self.finish(
              Self.failure(
                "camera_access_denied",
                "The user did not allow camera access.",
                details: nil
              )
            )
          }
        }
      }
    case .denied:
      finish(
        Self.failure(
          "camera_access_denied",
          "The user did not allow camera access.",
          details: nil
        )
      )
    case .restricted:
      finish(
        Self.failure(
          "camera_access_restricted",
          "The user is not allowed to use the camera.",
          details: nil
        )
      )
    @unknown default:
      finish(
        Self.failure(
          "camera_access_denied",
          "The user did not allow camera access.",
          details: nil
        )
      )
    }
  }

  private func requestMicrophone(granted: @escaping () -> Void) {
    switch AVCaptureDevice.authorizationStatus(for: .audio) {
    case .authorized:
      granted()
    case .notDetermined:
      AVCaptureDevice.requestAccess(for: .audio) { allowed in
        self.onMain {
          if allowed {
            granted()
          } else {
            self.finish(
              Self.failure(
                "microphone_access_denied",
                "The user did not allow microphone access.",
                details: nil
              )
            )
          }
        }
      }
    case .denied:
      finish(
        Self.failure(
          "microphone_access_denied",
          "The user did not allow microphone access.",
          details: nil
        )
      )
    case .restricted:
      finish(
        Self.failure(
          "microphone_access_restricted",
          "The user is not allowed to use the microphone.",
          details: nil
        )
      )
    @unknown default:
      finish(
        Self.failure(
          "microphone_access_denied",
          "The user did not allow microphone access.",
          details: nil
        )
      )
    }
  }

  private func presentCapture(video: Bool) {
    let picker = UIImagePickerController()
    picker.sourceType = .camera
    let available = UIImagePickerController.availableMediaTypes(for: .camera) ?? []
    let types = Self.supportedMediaTypes(available, video: video)
    guard !types.isEmpty else {
      finish(
        Self.failure(
          video ? "invalid_video" : "camera_access_restricted",
          video
            ? "Camera video is not available."
            : "Camera photo is not available.",
          details: available.joined(separator: ",")
        )
      )
      return
    }
    picker.mediaTypes = types
    picker.videoMaximumDuration = listingVideoSeconds
    let mode: UIImagePickerController.CameraCaptureMode = video ? .video : .photo
    let modes = UIImagePickerController.availableCaptureModes(for: .rear) ?? []
    if modes.contains(NSNumber(value: mode.rawValue)) {
      picker.cameraCaptureMode = mode
    }
    picker.delegate = self
    picker.presentationController?.delegate = self
    present(picker)
  }

  private func presentLegacyLibrary() {
    let status = PHPhotoLibrary.authorizationStatus()
    switch status {
    case .authorized:
      presentLibraryPicker(video: false)
    case .notDetermined:
      requestPhotoAccess { allowed in
        if allowed {
          self.presentLibraryPicker(video: false)
        } else {
          self.finish(
            Self.failure(
              "photo_access_denied",
              "The user did not allow photo access.",
              details: "status=\(status.rawValue)"
            )
          )
        }
      }
    case .restricted:
      finish(
        Self.failure(
          "photo_access_restricted",
          "The user is not allowed to use the photo.",
          details: nil
        )
      )
    default:
      finish(
        Self.failure(
          "photo_access_denied",
          "The user did not allow photo access.",
          details: "status=\(status.rawValue)"
        )
      )
    }
  }

  private func presentLegacyVideo() {
    presentLibraryPicker(video: true)
  }

  private func requestPhotoAccess(completion: @escaping (Bool) -> Void) {
    if #available(iOS 14, *) {
      PHPhotoLibrary.requestAuthorization(for: .readWrite) { status in
        self.onMain {
          completion(status == .authorized || status == .limited)
        }
      }
    } else {
      PHPhotoLibrary.requestAuthorization { status in
        self.onMain {
          completion(status == .authorized)
        }
      }
    }
  }

  private func presentLibraryPicker(video: Bool) {
    let picker = UIImagePickerController()
    picker.sourceType = .photoLibrary
    let available = UIImagePickerController.availableMediaTypes(for: .photoLibrary) ?? []
    let types = Self.supportedMediaTypes(available, video: video)
    if !types.isEmpty {
      picker.mediaTypes = types
    }
    picker.videoMaximumDuration = listingVideoSeconds
    picker.delegate = self
    picker.presentationController?.delegate = self
    present(picker)
  }

  func imagePickerController(
    _ picker: UIImagePickerController,
    didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
  ) {
    if let url = info[.mediaURL] as? URL {
      do {
        let path = try storeCopiedFile(at: url, typeIdentifier: "public.movie")
        log("camera video \(path)")
        dismiss(picker, then: returnsList ? [path] : path)
      } catch {
        log("camera video failed \(Self.describe(error))")
        dismiss(
          picker,
          then: Self.failure(
            "invalid_video",
            error.localizedDescription,
            details: Self.describe(error)
          )
        )
      }
      return
    }
    guard let image = info[.originalImage] as? UIImage else {
      log("camera photo missing originalImage keys=\(info.keys.map(\.rawValue))")
      dismiss(
        picker,
        then: Self.failure("invalid_image", "Could not decode image data.", details: nil)
      )
      return
    }
    do {
      let path = try writeImage(image)
      log("camera photo \(path)")
      dismiss(picker, then: returnsList ? [path] : path)
    } catch {
      log("camera photo failed \(Self.describe(error))")
      dismiss(
        picker,
        then: Self.failure(
          "invalid_image",
          error.localizedDescription,
          details: Self.describe(error)
        )
      )
    }
  }

  func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
    log("picker cancelled")
    dismiss(picker, then: returnsList ? [] : nil)
  }

  func presentationControllerDidDismiss(
    _ presentationController: UIPresentationController
  ) {
    // A programmatic dismiss delivers its result in the completion handler.
    // This path is only the interactive swipe, and only before that delivery.
    if loading || delivering { return }
    log("picker dismissed")
    finish(returnsList ? [] : nil)
  }

  private func present(_ controller: UIViewController) {
    guard let host = topViewController() else {
      log("no view controller to present from")
      finish(
        Self.failure(
          "invalid_image",
          "Could not present the photo picker.",
          details: "no-host"
        )
      )
      return
    }
    controller.presentationController?.delegate = self
    host.present(controller, animated: true)
  }

  private func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
    var controller = window?.rootViewController
    while let presented = controller?.presentedViewController {
      controller = presented
    }
    return controller
  }

  private func begin(_ result: @escaping FlutterResult) -> Bool {
    if pendingResult != nil {
      result(
        Self.failure(
          "multiple_request",
          "Cancelled by a second request.",
          details: nil
        )
      )
      return false
    }
    pendingResult = result
    loading = false
    return true
  }

  /// Replies only after the picker has left the screen.
  ///
  /// Sending the path while the dismiss animation is running makes Flutter
  /// rebuild the draft underneath the picker. The view then shakes and the
  /// engine crashes during the transition.
  private func dismiss(_ controller: UIViewController, then value: Any?) {
    onMain {
      self.delivering = true
      let deliver = {
        self.delivering = false
        self.finish(value)
      }
      if controller.presentingViewController == nil {
        deliver()
        return
      }
      controller.dismiss(animated: true, completion: deliver)
    }
  }

  private func finish(_ value: Any?) {
    onMain {
      let callback = self.pendingResult
      self.pendingResult = nil
      self.loading = false
      self.delivering = false
      if callback == nil {
        self.log("result ignored because it was already delivered")
        return
      }
      if let error = value as? FlutterError {
        self.log("result error \(error.code) \(error.message ?? "") \(error.details ?? "")")
      } else {
        self.log("result delivered")
      }
      callback?(value)
    }
  }

  private func onMain(_ work: @escaping () -> Void) {
    if Thread.isMainThread {
      work()
    } else {
      DispatchQueue.main.async(execute: work)
    }
  }

  private func writeImage(_ image: UIImage) throws -> String {
    var side: CGFloat = 2048
    var quality: CGFloat = 0.85
    var current = image
    for _ in 0..<4 {
      let scaled = scale(current, maxSide: side)
      if let data = scaled.jpegData(compressionQuality: quality),
        data.count <= Self.maxBytes
      {
        return try write(data, ext: ".jpg")
      }
      side = max(1024, side * 0.75)
      quality = max(0.5, quality - 0.15)
      current = scaled
    }
    guard let data = scale(image, maxSide: 1280).jpegData(compressionQuality: 0.5) else {
      throw PickerFailure.undecodable
    }
    return try write(data, ext: ".jpg")
  }

  private func scale(_ image: UIImage, maxSide: CGFloat) -> UIImage {
    let pixelWidth = image.size.width * image.scale
    let pixelHeight = image.size.height * image.scale
    let longest = max(pixelWidth, pixelHeight)
    if longest <= maxSide || longest == 0 { return image }
    let ratio = maxSide / longest
    let size = CGSize(
      width: floor(pixelWidth * ratio),
      height: floor(pixelHeight * ratio)
    )
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.opaque = true
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
      image.draw(in: CGRect(origin: .zero, size: size))
    }
  }

  private func storeCopiedFile(at url: URL, typeIdentifier: String) throws -> String {
    let accessed = url.startAccessingSecurityScopedResource()
    defer {
      if accessed { url.stopAccessingSecurityScopedResource() }
    }
    let ext = fileExtension(url: url, typeIdentifier: typeIdentifier)
    let destination = FileManager.default.temporaryDirectory
      .appendingPathComponent("listing-\(UUID().uuidString)\(ext)")
    if FileManager.default.fileExists(atPath: destination.path) {
      try FileManager.default.removeItem(at: destination)
    }
    try FileManager.default.copyItem(at: url, to: destination)
    return destination.path
  }

  private func fileByteCount(_ path: String) -> Int {
    let raw = try? FileManager.default.attributesOfItem(atPath: path)[.size]
    return (raw as? NSNumber)?.intValue ?? 0
  }

  /// ImageIO thumbnail. Avoids decoding a full camera-original bitmap.
  private func shrinkImageFileIfNeeded(_ path: String) throws -> String {
    if fileByteCount(path) <= Self.maxBytes { return path }
    let shrunk = try writeThumbnail(at: URL(fileURLWithPath: path))
    try? FileManager.default.removeItem(atPath: path)
    return shrunk
  }

  private func writeThumbnail(at url: URL) throws -> String {
    guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
      throw PickerFailure.undecodable
    }
    let options: [CFString: Any] = [
      kCGImageSourceCreateThumbnailFromImageAlways: true,
      kCGImageSourceThumbnailMaxPixelSize: 2048,
      kCGImageSourceCreateThumbnailWithTransform: true,
    ]
    guard
      let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
    else {
      throw PickerFailure.undecodable
    }
    var quality: CGFloat = 0.85
    let image = UIImage(cgImage: cg)
    for _ in 0..<4 {
      if let data = image.jpegData(compressionQuality: quality), data.count <= Self.maxBytes {
        return try write(data, ext: ".jpg")
      }
      quality = max(0.5, quality - 0.15)
    }
    guard let data = image.jpegData(compressionQuality: 0.5) else {
      throw PickerFailure.undecodable
    }
    return try write(data, ext: ".jpg")
  }

  private static func supportedMediaTypes(_ available: [String], video: Bool) -> [String] {
    available.filter { identifier in
      guard let type = UTType(identifier) else { return false }
      if video {
        return type.conforms(to: .movie) || type.conforms(to: .video)
      }
      return type.conforms(to: .image)
    }
  }

  private func fileExtension(url: URL, typeIdentifier: String) -> String {
    let existing = url.pathExtension.lowercased()
    if !existing.isEmpty { return ".\(existing)" }
    switch typeIdentifier {
    case "public.png":
      return ".png"
    case "public.heic", "public.heif":
      return ".heic"
    case "public.mpeg-4", "public.mp4":
      return ".mp4"
    case "com.apple.quicktime-movie", "public.movie":
      return ".mov"
    default:
      return ".jpg"
    }
  }

  private func write(_ data: Data, ext: String) throws -> String {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("listing-\(UUID().uuidString)\(ext)")
    try data.write(to: url, options: .atomic)
    return url.path
  }

  private func log(_ message: String) {
    #if DEBUG
    NSLog("[forsale media] %@", message)
    #endif
  }

  private static func failure(_ code: String, _ message: String, details: String?) -> FlutterError {
    FlutterError(code: code, message: message, details: details)
  }

  private static func describe(_ error: Error) -> String {
    let ns = error as NSError
    return "\(ns.domain) \(ns.code) \(ns.localizedDescription)"
  }
}

private enum PickerFailure: Error {
  case undecodable
}

@available(iOS 14, *)
extension ListingImagePicker: PHPickerViewControllerDelegate {
  fileprivate func presentPhotoPicker(limit: Int, video: Bool) {
    var configuration = PHPickerConfiguration()
    configuration.filter = video ? .videos : .images
    configuration.selectionLimit = limit
    configuration.preferredAssetRepresentationMode = .current
    if #available(iOS 15, *) {
      configuration.selection = .ordered
    }
    let picker = PHPickerViewController(configuration: configuration)
    picker.delegate = self
    picker.presentationController?.delegate = self
    log("present PHPicker video=\(video) limit=\(limit)")
    present(picker)
  }

  func picker(
    _ picker: PHPickerViewController,
    didFinishPicking results: [PHPickerResult]
  ) {
    guard !results.isEmpty else {
      log("PHPicker cancelled")
      dismiss(picker, then: returnsList ? [] : nil)
      return
    }
    loading = true
    let video = pickingVideo
    loadFiles(from: results, video: video) { paths, error in
      let value: Any?
      if paths.isEmpty {
        value = error
          ?? Self.failure(
            video ? "invalid_video" : "invalid_image",
            video ? "Could not cache the video file." : "Could not decode image data.",
            details: nil
          )
      } else if self.returnsList {
        value = paths
      } else {
        value = paths.first
      }
      self.dismiss(picker, then: value)
    }
  }

  private func loadFiles(
    from results: [PHPickerResult],
    video: Bool,
    completion: @escaping ([String], FlutterError?) -> Void
  ) {
    func step(_ index: Int, saved: [String], failure: FlutterError?) {
      if index >= results.count {
        onMain { completion(saved, failure) }
        return
      }
      loadFile(from: results[index].itemProvider, video: video) { path, error in
        var nextSaved = saved
        var nextFailure = failure
        if let path {
          nextSaved.append(path)
        } else if nextFailure == nil {
          nextFailure = error
        }
        step(index + 1, saved: nextSaved, failure: nextFailure)
      }
    }
    step(0, saved: [], failure: nil)
  }

  private func loadFile(
    from provider: NSItemProvider,
    video: Bool,
    completion: @escaping (String?, FlutterError?) -> Void
  ) {
    let registered = provider.registeredTypeIdentifiers
    log("registered \(registered.joined(separator: ", "))")
    guard let type = concreteType(in: registered, video: video) else {
      log("no concrete type among \(registered)")
      if video {
        completion(
          nil,
          Self.failure(
            "invalid_video",
            "Could not cache the video file.",
            details: registered.joined(separator: ",")
          )
        )
        return
      }
      loadImageObject(from: provider, completion: completion)
      return
    }
    provider.loadFileRepresentation(forTypeIdentifier: type) { url, error in
      if let url {
        do {
          let copied = try self.storeCopiedFile(at: url, typeIdentifier: type)
          if video {
            self.deliverVideo(path: copied, typeIdentifier: type, completion: completion)
            return
          }
          if self.fileByteCount(copied) <= Self.maxBytes {
            self.log("saved \(type) \(copied)")
            completion(copied, nil)
            return
          }
          self.onMain {
            do {
              let path = try self.shrinkImageFileIfNeeded(copied)
              self.log("shrunk \(type) \(path)")
              completion(path, nil)
            } catch {
              self.log("shrink \(type) failed \(Self.describe(error))")
              completion(
                nil,
                Self.failure(
                  "invalid_image",
                  error.localizedDescription,
                  details: Self.describe(error)
                )
              )
            }
          }
          return
        } catch {
          self.log("copy \(type) failed \(Self.describe(error))")
        }
      } else {
        self.log("loadFileRepresentation \(type) failed \(error.map(Self.describe) ?? "nil")")
      }
      if video {
        completion(
          nil,
          Self.failure(
            "invalid_video",
            error?.localizedDescription ?? "Could not cache the video file.",
            details: error.map(Self.describe)
          )
        )
        return
      }
      if !Self.abstractTypes.contains(type), provider.hasItemConformingToTypeIdentifier(type) {
        provider.loadDataRepresentation(forTypeIdentifier: type) { data, dataError in
          if let data, !data.isEmpty {
            do {
              let ext = self.fileExtension(
                url: URL(fileURLWithPath: "photo"),
                typeIdentifier: type
              )
              let copied = try self.write(data, ext: ext)
              if data.count <= Self.maxBytes {
                self.log("saved data \(type) \(copied) bytes=\(data.count)")
                completion(copied, nil)
                return
              }
              self.onMain {
                do {
                  let path = try self.shrinkImageFileIfNeeded(copied)
                  completion(path, nil)
                } catch {
                  completion(
                    nil,
                    Self.failure(
                      "invalid_image",
                      error.localizedDescription,
                      details: Self.describe(error)
                    )
                  )
                }
              }
              return
            } catch {
              self.log("write data \(type) failed \(Self.describe(error))")
            }
          }
          let described = dataError.map(Self.describe) ?? error.map(Self.describe)
          self.log("loadDataRepresentation \(type) failed \(described ?? "nil")")
          self.loadImageObject(from: provider, completion: completion)
        }
        return
      }
      self.loadImageObject(from: provider, completion: completion)
    }
  }

  private func loadImageObject(
    from provider: NSItemProvider,
    completion: @escaping (String?, FlutterError?) -> Void
  ) {
    guard provider.canLoadObject(ofClass: UIImage.self) else {
      completion(
        nil,
        Self.failure("invalid_image", "Could not decode image data.", details: nil)
      )
      return
    }
    provider.loadObject(ofClass: UIImage.self) { object, error in
      self.onMain {
        guard let image = object as? UIImage else {
          completion(
            nil,
            Self.failure(
              "invalid_image",
              error?.localizedDescription ?? "Could not decode image data.",
              details: error.map(Self.describe)
            )
          )
          return
        }
        do {
          let path = try self.writeImage(image)
          completion(path, nil)
        } catch {
          completion(
            nil,
            Self.failure(
              "invalid_image",
              error.localizedDescription,
              details: Self.describe(error)
            )
          )
        }
      }
    }
  }

  private func concreteType(in identifiers: [String], video: Bool) -> String? {
    let preferred = video ? Self.videoTypes : Self.imageTypes
    if let match = preferred.first(where: identifiers.contains) {
      return match
    }
    return identifiers.first { identifier in
      if Self.abstractTypes.contains(identifier) { return false }
      guard let type = UTType(identifier) else { return false }
      if video {
        return type.conforms(to: .movie) || type.conforms(to: .video)
      }
      return type.conforms(to: .image)
    }
  }

  /// MP4 and QuickTime are stored as picked. Other movies the system can
  /// read are exported to MP4 so the listing bucket can accept them.
  private func deliverVideo(
    path: String,
    typeIdentifier: String,
    completion: @escaping (String?, FlutterError?) -> Void
  ) {
    if Self.compatibleVideo(typeIdentifier, path: path) {
      log("saved \(typeIdentifier) \(path)")
      completion(path, nil)
      return
    }
    let asset = AVURLAsset(url: URL(fileURLWithPath: path))
    guard let session = AVAssetExportSession(
      asset: asset,
      presetName: AVAssetExportPresetHighestQuality
    ) else {
      completion(
        nil,
        Self.failure(
          "invalid_video",
          "Could not convert the video.",
          details: typeIdentifier
        )
      )
      return
    }
    let output = FileManager.default.temporaryDirectory
      .appendingPathComponent("listing-\(UUID().uuidString).mp4")
    session.outputURL = output
    session.outputFileType = .mp4
    session.shouldOptimizeForNetworkUse = true
    session.exportAsynchronously {
      self.onMain {
        if session.status == .completed {
          try? FileManager.default.removeItem(atPath: path)
          self.log("exported \(typeIdentifier) \(output.path)")
          completion(output.path, nil)
          return
        }
        try? FileManager.default.removeItem(at: output)
        completion(
          nil,
          Self.failure(
            "invalid_video",
            session.error?.localizedDescription ?? "Could not convert the video.",
            details: typeIdentifier
          )
        )
      }
    }
  }

  private static func compatibleVideo(_ type: String, path: String) -> Bool {
    let ext = (path as NSString).pathExtension.lowercased()
    if ext == "mp4" || ext == "m4v" || ext == "mov" { return true }
    guard let ut = UTType(type) else { return false }
    return ut.conforms(to: .mpeg4Movie) || ut.conforms(to: .quickTimeMovie)
  }
}
