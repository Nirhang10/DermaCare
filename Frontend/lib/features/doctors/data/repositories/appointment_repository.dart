import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import 'doctor_repository.dart';
import '../../domain/models/appointment.dart';

class AppointmentRepository {
  AppointmentRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  final ApiClient _apiClient;

  Future<String> createCreditTopUpOrder() async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/payments/orders/create/',
        data: {
          'order_type': 'credit_top_up',
          'amount_paisa': 500000,
        },
      );
      final orderId = _optionalString(_asMap(response.data)['id']);
      if (orderId == null) {
        throw const FormatException('The eSewa order response has no ID.');
      }
      return orderId;
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<AppointmentCreditCheckout> initiateCreditTopUpCheckout(
    String orderId,
  ) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/payments/checkout/initiate/',
        data: {'order_id': orderId, 'gateway': 'esewa'},
      );
      final data = _asMap(response.data);
      final checkoutUrl = _optionalString(data['checkout_url']);
      final reference = _optionalString(data['transaction_uuid']);
      if (checkoutUrl == null || reference == null) {
        throw const FormatException(
          'The eSewa response is missing its checkout URL or transaction reference.',
        );
      }
      return AppointmentCreditCheckout(
        checkoutUrl: checkoutUrl,
        attemptReference: reference,
      );
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<bool> verifyCreditTopUp(String attemptReference) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/payments/verify/',
        data: {'attempt_reference': attemptReference},
      );
      final verified = _asMap(response.data)['is_verified'];
      return verified == true;
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<int> getCreditBalancePaisa() async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        '/consultations/credits/',
      );
      final data = _asMap(response.data);
      final balance = data['balance_paisa'];
      if (balance is! num) {
        throw const FormatException(
          'The appointment credit balance must be a number.',
        );
      }
      return balance.toInt();
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<List<Appointment>> getAppointments() async {
    try {
      final response = await _apiClient.get<List<dynamic>>(
        '/consultations/appointments/',
      );
      final data = response.data;
      if (data is! List) {
        throw const FormatException(
          'The appointments response must be a JSON array.',
        );
      }
      return data
          .map((item) => AppointmentData.fromJson(_asMap(item)))
          .toList();
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<Appointment> getAppointment(String id) async {
    try {
      final response = await _apiClient.get<Map<String, dynamic>>(
        '/consultations/appointments/${Uri.encodeComponent(id)}/',
      );
      return AppointmentData.fromJson(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<Appointment> bookAppointment({
    required String slotId,
    required AppointmentType type,
    String? symptoms,
  }) async {
    try {
      final response = await _apiClient.post<Map<String, dynamic>>(
        '/consultations/book/',
        data: {
          'slot_id': slotId,
          'type': type == AppointmentType.video ? 'video' : 'in_person',
          'symptoms': symptoms ?? '',
        },
      );
      return AppointmentData.fromJson(_asMap(response.data));
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<void> cancelAppointment(String id, {required String reason}) async {
    try {
      await _apiClient.post<void>(
        '/consultations/appointments/${Uri.encodeComponent(id)}/cancel/',
        data: {'reason': reason},
      );
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<void> rescheduleAppointment(
    String id, {
    required String newSlotId,
  }) async {
    try {
      await _apiClient.post<void>(
        '/consultations/appointments/${Uri.encodeComponent(id)}/reschedule/',
        data: {'new_slot_id': newSlotId},
      );
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }
}

class AppointmentCreditCheckout {
  const AppointmentCreditCheckout({
    required this.checkoutUrl,
    required this.attemptReference,
  });

  final String checkoutUrl;
  final String attemptReference;
}

class AppointmentData {
  static Appointment fromJson(Map<String, dynamic> json) {
    final doctorData = json['doctor'];
    final doctor = doctorData is Map
        ? DoctorData.fromJson(_asMap(doctorData))
        : null;
    final type = json['type']?.toString().toLowerCase();
    return Appointment(
      id: _string(json['id']),
      doctorId: _string(json['doctorId']),
      userId: _string(json['userId']),
      dateTime: _dateTime(json['dateTime']),
      type: type == 'in_person' || type == 'inperson'
          ? AppointmentType.inPerson
          : AppointmentType.video,
      status: _status(json['status']),
      fee: _integer(json['fee']),
      doctor: doctor,
      symptoms: _optionalString(json['symptoms']),
      notes: _optionalString(json['notes']),
      roomChannel: _optionalString(json['roomChannel']),
      meetingLink: _optionalString(json['roomChannel']),
      createdAt: _optionalDateTime(json['createdAt']),
    );
  }
}

AppointmentStatus _status(Object? value) {
  switch (value?.toString().toLowerCase().replaceAll('_', '')) {
    case 'confirmed':
      return AppointmentStatus.confirmed;
    case 'inprogress':
      return AppointmentStatus.inProgress;
    case 'completed':
      return AppointmentStatus.completed;
    case 'cancelled':
      return AppointmentStatus.cancelled;
    case 'noshow':
      return AppointmentStatus.noShow;
    default:
      return AppointmentStatus.scheduled;
  }
}

Map<String, dynamic> _asMap(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw const FormatException(
    'The appointment response must be a JSON object.',
  );
}

String _string(Object? value) => value?.toString() ?? '';

String? _optionalString(Object? value) {
  if (value == null) return null;
  final result = value.toString();
  return result.isEmpty ? null : result;
}

int _integer(Object? value) {
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

DateTime _dateTime(Object? value) {
  final result = DateTime.tryParse(value?.toString() ?? '');
  if (result == null) {
    throw const FormatException('The appointment dateTime is invalid.');
  }
  return result;
}

DateTime? _optionalDateTime(Object? value) {
  if (value == null) return null;
  return DateTime.tryParse(value.toString());
}
