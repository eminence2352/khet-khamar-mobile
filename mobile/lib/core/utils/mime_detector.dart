import 'dart:io';

/// Detects an image's MIME type by reading its file signature ("magic
/// numbers") directly from disk, rather than trusting a file extension or
/// OS-reported metadata — both of which can be missing or wrong for files
/// picked from certain sources (e.g. some files in Android's Downloads
/// folder come back from image_picker with no extension and a null
/// XFile.mimeType).
Future<String?> detectImageMimeType(String filePath) async {
  final file = File(filePath);
  final raf = await file.open();
  final bytes = await raf.read(12);
  await raf.close();

  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }

  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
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
    return 'image/webp';
  }

  return null;
}
