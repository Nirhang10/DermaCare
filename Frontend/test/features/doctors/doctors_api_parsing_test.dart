import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';

import 'package:derma_care/features/doctors/data/repositories/appointment_repository.dart';
import 'package:derma_care/features/doctors/data/repositories/doctor_repository.dart';
import 'package:derma_care/features/doctors/domain/models/appointment.dart';
import 'package:derma_care/features/doctors/domain/models/doctor.dart';

void main() {
  test('extracts readable nested validation errors', () {
    final exception = ApiRequestException.fromDio(
      DioException(
        requestOptions: RequestOptions(path: '/consultations/book/'),
        response: Response(
          requestOptions: RequestOptions(path: '/consultations/book/'),
          statusCode: 400,
          data: {
            'error': {
              'code': 'validation_error',
              'message': 'Validation failed for the submitted data.',
              'details': {
                'entitlement': [
                  'You have no remaining consultation credits on your current plan.',
                ],
              },
            },
          },
        ),
      ),
    );

    expect(
      exception.message,
      'You have no remaining consultation credits on your current plan.',
    );
  });

  group('Doctor response parsing', () {
    test('maps backend doctor fields and preserves specialty label', () {
      final doctor = DoctorData.fromJson({
        'id': 'e69a0c1e',
        'name': 'Dr. Kiran Rai',
        'specialty': 'Medical Dermatology',
        'qualifications': 'MBBS, MD',
        'experience': 8,
        'rating': '4.7',
        'totalReviews': 21,
        'consultationFee': '1200',
        'availableDays': [1, 3, 5],
        'photoUrl': 'https://example.test/doctor.png',
        'hospital': 'City Clinic',
        'about': 'Skin specialist',
        'languages': ['English', 'Nepali'],
        'isAvailableToday': true,
        'isVerified': true,
      });

      expect(doctor.id, 'e69a0c1e');
      expect(doctor.specialty, DoctorSpecialty.dermatologist);
      expect(doctor.specialtyText, 'Medical Dermatology');
      expect(doctor.rating, 4.7);
      expect(doctor.consultationFee, 1200);
      expect(doctor.availableDays, [1, 3, 5]);
      expect(doctor.photoUrl, 'https://example.test/doctor.png');
      expect(doctor.isAvailableToday, isTrue);
      expect(doctor.isVerified, isTrue);
    });

    test('maps slot IDs, date-specific times, availability and range', () {
      final date = DateTime(2026, 11, 29);
      final slot = SlotData.fromJson({
        'id': 'slot-42',
        'startTime': '09:30:00',
        'endTime': '10:00:00',
        'isAvailable': true,
        'timeRange': '9:30 AM - 10:00 AM',
      }, date);

      expect(slot.id, 'slot-42');
      expect(slot.startTime, DateTime(2026, 11, 29, 9, 30));
      expect(slot.endTime, DateTime(2026, 11, 29, 10));
      expect(slot.isAvailable, isTrue);
      expect(slot.timeRange, '9:30 AM - 10:00 AM');
    });
  });

  test('maps appointment response and nested doctor fields', () {
    final appointment = AppointmentData.fromJson({
      'id': 'appointment-9',
      'doctorId': 'doctor-2',
      'userId': 'user-1',
      'dateTime': '2026-12-01T10:30:00Z',
      'type': 'in_person',
      'status': 'in_progress',
      'fee': '900',
      'doctor': {
        'id': 'doctor-2',
        'name': 'Dr. Mina',
        'specialty': 'Trichology',
        'qualifications': 'MBBS',
      },
      'symptoms': 'Dryness',
      'notes': 'Follow up',
      'roomChannel': 'room-abc',
      'createdAt': '2026-11-20T08:00:00Z',
    });

    expect(appointment.id, 'appointment-9');
    expect(appointment.type, AppointmentType.inPerson);
    expect(appointment.status, AppointmentStatus.inProgress);
    expect(appointment.fee, 900);
    expect(appointment.doctor?.specialtyText, 'Trichology');
    expect(appointment.symptoms, 'Dryness');
    expect(appointment.roomChannel, 'room-abc');
  });
}
