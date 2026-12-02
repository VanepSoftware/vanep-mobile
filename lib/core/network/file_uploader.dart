import 'package:dio/dio.dart';

import 'package:vanep_mobile/core/media/photo_failure.dart';
import 'package:vanep_mobile/core/network/api_error_codes.dart';
import 'package:vanep_mobile/core/network/api_problem.dart';

class FileUploader {
  const FileUploader({required this.dio});

  final Dio dio;

  Future<void> upload(
    String endpoint, {
    required String path,
    required String fileName,
    ProgressCallback? onSendProgress,
  }) async {
    await dio.post<void>(
      endpoint,
      data: await multipartForm(path: path, fileName: fileName),
      onSendProgress: onSendProgress,
    );
  }

  Future<Map<String, Object?>> createWithFile(
    String endpoint, {
    required String path,
    required String fileName,
    Map<String, String> fields = const {},
    ProgressCallback? onSendProgress,
  }) async {
    final response = await dio.post<Map<String, dynamic>>(
      endpoint,
      data: await multipartForm(path: path, fileName: fileName, fields: fields),
      onSendProgress: onSendProgress,
    );
    return response.data ?? const {};
  }

  Future<FormData> multipartForm({
    required String path,
    required String fileName,
    Map<String, String> fields = const {},
  }) async {
    return FormData.fromMap({
      ...fields,
      'file': await MultipartFile.fromFile(path, filename: fileName),
    });
  }
}

const Map<String, PhotoFailure> _photoFailuresByCode = {
  ApiErrorCodes.mediaFileTooLarge: PhotoFailure.tooLarge,
  ApiErrorCodes.requestPayloadTooLarge: PhotoFailure.tooLarge,
  ApiErrorCodes.mediaMimeNotAllowed: PhotoFailure.unsupportedType,
  ApiErrorCodes.mediaFileUnreadable: PhotoFailure.unsupportedType,
  ApiErrorCodes.mediaFileRequired: PhotoFailure.unsupportedType,
  ApiErrorCodes.authForbidden: PhotoFailure.permissionDenied,
};

PhotoFailure photoFailureFrom(DioException error) {
  final problem = ApiProblem.fromDioException(error);
  if (problem.isNetworkFailure) return PhotoFailure.network;
  final mapped = _photoFailuresByCode[problem.code];
  if (mapped != null) return mapped;
  // Nginx/gateway can reject an oversized upload before the API builds JSON.
  if (problem.code == null && problem.status == 413) {
    return PhotoFailure.tooLarge;
  }
  return PhotoFailure.unexpected;
}
