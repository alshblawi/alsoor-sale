import 'dart:typed_data';

/// What the story publisher can safely hand to the playback engines.
///
/// iOS AVPlayer and Android ExoPlayer both play MP4 and QuickTime (MOV/M4V)
/// when the video is H.264 or HEVC. WebM is not offered: AVPlayer does not
/// decode it. HEIC is converted to JPEG before upload because the story
/// bucket stores a delivery file, and the original bytes stay on the device.
enum StoryDelivery {
  jpeg,
  png,
  webp,
  gif,
  mp4,
  quicktime,
  heicStill,
  unsupported,
}

class StoryMediaKind {
  const StoryMediaKind(this.delivery);

  final StoryDelivery delivery;

  bool get isVideo =>
      delivery == StoryDelivery.mp4 || delivery == StoryDelivery.quicktime;

  bool get isImage =>
      delivery == StoryDelivery.jpeg ||
      delivery == StoryDelivery.png ||
      delivery == StoryDelivery.webp ||
      delivery == StoryDelivery.gif ||
      delivery == StoryDelivery.heicStill;

  /// WebM and unknown signatures. Never reported as playable.
  bool get unsupported => delivery == StoryDelivery.unsupported;

  /// HEIC/HEIF stills are decoded to JPEG. The source file is not overwritten.
  bool get transcodeToJpeg => delivery == StoryDelivery.heicStill;

  String get mime => switch (delivery) {
    StoryDelivery.jpeg || StoryDelivery.heicStill => 'image/jpeg',
    StoryDelivery.png => 'image/png',
    StoryDelivery.webp => 'image/webp',
    StoryDelivery.gif => 'image/gif',
    StoryDelivery.mp4 => 'video/mp4',
    StoryDelivery.quicktime => 'video/quicktime',
    StoryDelivery.unsupported => '',
  };
}

/// Identifies a story file from its signature, not its filename.
StoryMediaKind sniffStoryMedia(List<int> bytes) {
  if (bytes.length >= 4 &&
      bytes[0] == 0x1A &&
      bytes[1] == 0x45 &&
      bytes[2] == 0xDF &&
      bytes[3] == 0xA3) {
    return const StoryMediaKind(StoryDelivery.unsupported);
  }
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return const StoryMediaKind(StoryDelivery.jpeg);
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return const StoryMediaKind(StoryDelivery.png);
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 &&
      bytes[1] == 0x49 &&
      bytes[2] == 0x46 &&
      bytes[3] == 0x46 &&
      bytes[8] == 0x57 &&
      bytes[9] == 0x45 &&
      bytes[10] == 0x42 &&
      bytes[11] == 0x50) {
    return const StoryMediaKind(StoryDelivery.webp);
  }
  if (bytes.length >= 6) {
    final gif = String.fromCharCodes(bytes.sublist(0, 6));
    if (gif == 'GIF87a' || gif == 'GIF89a') {
      return const StoryMediaKind(StoryDelivery.gif);
    }
  }
  if (bytes.length >= 12 &&
      bytes[4] == 0x66 &&
      bytes[5] == 0x74 &&
      bytes[6] == 0x79 &&
      bytes[7] == 0x70) {
    final brand = String.fromCharCodes(bytes.sublist(8, 12));
    const heic = {
      'heic',
      'heix',
      'hevc',
      'hevx',
      'heim',
      'heis',
      'mif1',
      'msf1',
      'heif',
    };
    if (heic.contains(brand)) {
      return const StoryMediaKind(StoryDelivery.heicStill);
    }
    const quicktime = {'qt  '};
    if (quicktime.contains(brand)) {
      return const StoryMediaKind(StoryDelivery.quicktime);
    }
    const mp4 = {
      'isom',
      'iso2',
      'mp41',
      'mp42',
      'avc1',
      'M4V ',
      'M4VH',
      'hvc1',
      'hev1',
      'dash',
    };
    if (mp4.contains(brand)) return const StoryMediaKind(StoryDelivery.mp4);
  }
  return const StoryMediaKind(StoryDelivery.unsupported);
}

/// JPEG bytes start with the SOI marker. Used after a still is transcoded.
bool looksLikeJpeg(Uint8List bytes) =>
    bytes.length >= 3 &&
    bytes[0] == 0xFF &&
    bytes[1] == 0xD8 &&
    bytes[2] == 0xFF;
