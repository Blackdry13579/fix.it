import 'package:dio/dio.dart';

import '../../domain/entities/photo_attachment.dart';

/// Demande une signature à l'API, puis envoie la photo directement au stockage.
class PhotosRemoteDataSource {
  const PhotosRemoteDataSource(this._dio, {Dio? storageDio})
    : _storageDio = storageDio;
  final Dio _dio;
  final Dio? _storageDio;

  Future<String> upload(PhotoAttachment photo) async {
    final signed = await _dio.post<dynamic>('/uploads/sign');
    final data =
        (signed.data as Map<String, dynamic>)['data'] as Map<String, dynamic>;
    final target = Uri.parse(data['uploadUrl'] as String);
    if (target.scheme != 'https' || target.host != 'api.cloudinary.com') {
      throw const FormatException('Adresse de stockage invalide.');
    }
    // Dio distinct : ne jamais envoyer le jeton de connexion à Cloudinary.
    Response<dynamic> response;
    try {
      response = await (_storageDio ?? Dio()).postUri<dynamic>(
        target,
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(photo.bytes, filename: photo.name),
          'api_key': data['apiKey'],
          'timestamp': data['timestamp'],
          'signature': data['signature'],
          'folder': data['folder'],
        }),
        options: Options(
          receiveTimeout: const Duration(seconds: 30),
          sendTimeout: const Duration(seconds: 30),
        ),
      );
    } on DioException catch (error) {
      if (error.response == null) rethrow;
      // Un refus du fournisseur ne signifie pas que la session FixIt a expiré.
      throw DioException(
        requestOptions: error.requestOptions,
        response: Response<dynamic>(
          requestOptions: error.requestOptions,
          statusCode: 503,
          data: {
            'error': {
              'message': 'Le stockage a refusé la photo. Réessayez plus tard.',
            },
          },
        ),
      );
    }
    final url = (response.data as Map<String, dynamic>)['secure_url'] as String;
    final parsed = Uri.parse(url);
    if (parsed.scheme != 'https' || parsed.host != 'res.cloudinary.com') {
      throw const FormatException('Adresse de photo invalide.');
    }
    return url;
  }
}
