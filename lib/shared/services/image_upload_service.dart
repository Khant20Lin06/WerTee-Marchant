import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/di/providers.dart';
import '../../core/errors/error_mapper.dart';
import '../../core/network/api_client.dart';

class ImageUploadService {
  const ImageUploadService(this._api);
  final ApiClient _api;

  Future<String> uploadMenuItemImage(XFile file, String branchId) async {
    final bytes = await file.readAsBytes();
    final fileName = file.name.isNotEmpty ? file.name : 'image.jpg';
    final mime = _mimeFromName(fileName);

    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(
        bytes,
        filename: fileName,
        contentType: DioMediaType(mime.split('/')[0], mime.split('/')[1]),
      ),
    });

    final res = await _api.uploadFile<Map<String, dynamic>>(
      '/uploads/menu-items/$branchId',
      formData,
    );

    final data = res.data;
    final url = (data?['url'] ?? data?['data']?['url']) as String?;
    if (url == null || url.isEmpty) {
      throw mapError(Exception('Upload succeeded but no URL returned'));
    }
    return url;
  }

  String _mimeFromName(String name) {
    final ext = name.split('.').last.toLowerCase();
    return switch (ext) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png'           => 'image/png',
      'webp'          => 'image/webp',
      _               => 'image/jpeg',
    };
  }
}

final imageUploadServiceProvider = Provider<ImageUploadService>(
  (ref) => ImageUploadService(ref.watch(apiClientProvider)),
);
