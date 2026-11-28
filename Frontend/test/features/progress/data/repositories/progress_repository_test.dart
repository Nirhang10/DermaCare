import 'package:derma_care/core/network/api_client.dart';
import 'package:derma_care/core/storage/secure_storage_service.dart';
import 'package:derma_care/features/progress/data/repositories/progress_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses progress photos from the backend photo representation', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response(requestOptions: options, data: [_photoJson]),
          );
        },
      ),
    );
    final repository = ProgressRepository(
      apiClient: ApiClient(dio: dio, storage: _TestSecureStorage()),
    );

    final photos = await repository.getPhotos();

    expect(request?.path, '/photos/');
    expect(request?.headers['Authorization'], 'Bearer test-token');
    expect(photos, hasLength(1));
    expect(photos.single.angle, 'front');
    expect(photos.single.fileSize, 24576);
    expect(photos.single.contentType, 'image/jpeg');
    expect(photos.single.signedUrl, 'https://example.test/signed-photo');
    expect(photos.single.createdAt, DateTime.utc(2026, 11, 25, 9));
  });

  test('parses weekly check-ins without converting them into journal logs', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response(requestOptions: options, data: [_checkInJson]),
          );
        },
      ),
    );
    final repository = ProgressRepository(
      apiClient: ApiClient(dio: dio, storage: _TestSecureStorage()),
    );

    final checkIns = await repository.getWeeklyCheckIns();

    expect(request?.path, '/prescriptions/check-ins/history/');
    final checkIn = checkIns.single;
    expect(checkIn.weekNumber, 3);
    expect(checkIn.status, 'reviewed');
    expect(checkIn.frontPhotoUrl, 'https://example.test/front');
    expect(checkIn.patientNote, 'Redness has improved');
    expect(checkIn.dermatologistFeedback, 'Continue the current routine');
    expect(checkIn.reviewedAt, DateTime.utc(2026, 11, 25, 10));
  });
}

class _TestSecureStorage extends SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'test-token';
}

final Map<String, Object?> _photoJson = {
  'id': 'photo-uuid',
  'angle': 'front',
  'file_size': 24576,
  'content_type': 'image/jpeg',
  'signed_url': 'https://example.test/signed-photo',
  'created_at': '2026-11-25T09:00:00Z',
};

final Map<String, Object?> _checkInJson = {
  'id': 'check-in-uuid',
  'weekNumber': 3,
  'status': 'reviewed',
  'frontPhotoUrl': 'https://example.test/front',
  'leftPhotoUrl': null,
  'rightPhotoUrl': null,
  'patientNote': 'Redness has improved',
  'dermatologistFeedback': 'Continue the current routine',
  'reviewedAt': '2026-11-25T10:00:00Z',
  'submittedAt': '2026-11-24T11:00:00Z',
};
