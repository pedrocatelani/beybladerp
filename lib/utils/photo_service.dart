import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

const maxPhotoBytes = 1024 * 1024;

class PhotoTooLargeException implements Exception {
  const PhotoTooLargeException();
}

Future<String?> pickPhotoBase64(ImageSource source) async {
  final file = await ImagePicker().pickImage(
    source: source,
    maxWidth: 512,
    maxHeight: 512,
    imageQuality: 80,
  );
  if (file == null) return null;
  final bytes = await file.readAsBytes();
  if (bytes.length >= maxPhotoBytes) throw const PhotoTooLargeException();
  return base64Encode(bytes);
}

Future<String> downloadPhotoBase64(String url) async {
  final sized =
      url.contains('=s')
          ? url.replaceFirst(RegExp(r'=s\d+(-c)?$'), '=s256-c')
          : url;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client.getUrl(Uri.parse(sized));
    final response = await request.close().timeout(const Duration(seconds: 15));
    if (response.statusCode != 200) return '';
    final builder = BytesBuilder(copy: false);
    await for (final chunk in response) {
      builder.add(chunk);
      if (builder.length >= maxPhotoBytes) return '';
    }
    return base64Encode(builder.takeBytes());
  } catch (_) {
    return '';
  } finally {
    client.close(force: true);
  }
}

Uint8List? decodePhoto(String base64Photo) {
  if (base64Photo.isEmpty) return null;
  try {
    final bytes = base64Decode(base64Photo);
    return bytes.isEmpty ? null : bytes;
  } catch (_) {
    return null;
  }
}
