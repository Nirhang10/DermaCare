import 'package:derma_care/core/network/api_client.dart';
import 'package:derma_care/core/storage/secure_storage_service.dart';
import 'package:derma_care/features/prescriptions/data/repositories/prescriptions_repository.dart';
import 'package:derma_care/features/prescriptions/domain/models/prescription.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('loads and parses prescriptions using the authenticated API client', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response(
              requestOptions: options,
              data: [_prescriptionJson],
            ),
          );
        },
      ),
    );
    final repository = PrescriptionsRepository(
      apiClient: ApiClient(dio: dio, storage: _TestSecureStorage()),
    );

    final prescriptions = await repository.getPrescriptions();

    expect(request?.path, '/prescriptions/');
    expect(request?.headers['Authorization'], 'Bearer test-token');
    expect(prescriptions, hasLength(1));
    final prescription = prescriptions.single;
    expect(prescription.id, 'prescription-uuid');
    expect(prescription.status, PrescriptionStatus.active);
    expect(prescription.doctor?.name, 'Dr. Example');
    expect(prescription.version, 2);
    expect(prescription.isPublished, isTrue);
    expect(prescription.medications.single.beforeMeal, isTrue);
    expect(prescription.followUpDate, DateTime(2026, 12, 1));
    expect(prescription.labTests, ['Patch test']);
  });

  test('loads an individual prescription from its UUID route', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://api.example.test'));
    RequestOptions? request;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          request = options;
          handler.resolve(
            Response(requestOptions: options, data: _prescriptionJson),
          );
        },
      ),
    );
    final repository = PrescriptionsRepository(
      apiClient: ApiClient(dio: dio, storage: _TestSecureStorage()),
    );

    final prescription = await repository.getPrescription('prescription-uuid');

    expect(request?.path, '/prescriptions/prescription-uuid/');
    expect(prescription.diagnosis, 'Contact dermatitis');
  });
}

class _TestSecureStorage extends SecureStorageService {
  @override
  Future<String?> getAccessToken() async => 'test-token';
}

final Map<String, Object?> _prescriptionJson = {
  'id': 'prescription-uuid',
  'doctorId': 'doctor-uuid',
  'userId': 'patient-uuid',
  'medications': [
    {
      'name': 'Cream',
      'dosage': 'Apply a thin layer',
      'frequency': 'Twice daily',
      'duration': '14 days',
      'instructions': 'Avoid the eyes',
      'beforeMeal': true,
    },
  ],
  'diagnosis': 'Contact dermatitis',
  'prescribedDate': '2026-11-20T08:30:00Z',
  'status': 'active',
  'doctor': {
    'id': 'doctor-uuid',
    'name': 'Dr. Example',
    'specialty': 'dermatologist',
    'qualifications': 'MBBS, MD',
    'experience': 8,
    'rating': 4.7,
    'totalReviews': 24,
    'consultationFee': 1500,
    'availableDays': [1, 3, 5],
    'photoUrl': 'https://example.test/doctor.jpg',
    'hospital': 'Skin Clinic',
    'about': 'Dermatologist',
    'languages': ['English', 'Nepali'],
    'isAvailableToday': true,
    'isVerified': true,
  },
  'notes': 'Follow the instructions',
  'followUpDate': '2026-12-01',
  'labTests': ['Patch test'],
  'version': 2,
  'isPublished': true,
};
