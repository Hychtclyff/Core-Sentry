import 'dart:io';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_image_compress/flutter_image_compress.dart';

class StorageService {
  static const _cloudName = "dcjceuufb";
  static const _uploadPreset = "preset_papa";

  static Future<String?> uploadImage(File file, String fileName) async {
    final String filePath = file.path.toLowerCase();
    if (!filePath.endsWith('.jpg') &&
        !filePath.endsWith('.jpeg') &&
        !filePath.endsWith('.png')) {
      throw Exception("Format ditolak! Harap pilih gambar JPG atau PNG.");
    }

    final isPng = filePath.endsWith('.png');
    final compressFormat = isPng ? CompressFormat.png : CompressFormat.jpeg;

    final compressedBytes = await FlutterImageCompress.compressWithFile(
      file.absolute.path,
      minWidth: 1000,
      minHeight: 1000,
      quality: 70,
      format: compressFormat,
    );

    if (compressedBytes == null) throw Exception("Gagal mengkompresi gambar.");

    final url = Uri.parse(
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload',
    );
    final request = http.MultipartRequest('POST', url)
      ..fields['upload_preset'] = _uploadPreset
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          compressedBytes,
          filename: '${fileName.split('/').last}.jpg',
        ),
      );

    final response = await request.send();
    final responseData = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final jsonResponse = jsonDecode(responseData);
      return jsonResponse['secure_url'];
    } else {
      throw Exception("Cloudinary menolak: $responseData");
    }
  }
}
