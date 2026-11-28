import 'package:dio/dio.dart';

import '../../../../core/utils/constants.dart';
import '../../domain/models/appointment.dart';
import '../../domain/models/doctor.dart';

class DoctorRepository {
  DoctorRepository({Dio? client})
    : _client =
          client ??
          Dio(
            BaseOptions(
              baseUrl: ApiConstants.baseUrl,
              connectTimeout: ApiConstants.connectTimeout,
              receiveTimeout: ApiConstants.receiveTimeout,
            ),
          );

  final Dio _client;

  Future<List<Doctor>> getDoctors({
    DoctorSpecialty? specialty,
    bool? availableToday,
  }) async {
    try {
      final response = await _client.get<List<dynamic>>(
        '/consultations/doctors/',
        queryParameters: specialty == null
            ? null
            : {'specialty': specialty.name},
      );
      final doctors = _asList(
        response.data,
        'doctors',
      ).map((item) => DoctorData.fromJson(_asMap(item, 'doctor'))).toList();
      if (availableToday == true) {
        return doctors.where((doctor) => doctor.isAvailableToday).toList();
      }
      return doctors;
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<Doctor> getDoctor(String id) async {
    try {
      final response = await _client.get<Map<String, dynamic>>(
        '/consultations/doctors/${Uri.encodeComponent(id)}/',
      );
      return DoctorData.fromJson(_asMap(response.data, 'doctor'));
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }

  Future<List<TimeSlot>> getAvailableSlots(
    String doctorId,
    DateTime date,
  ) async {
    final dateText =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
    try {
      final response = await _client.get<List<dynamic>>(
        '/consultations/doctors/${Uri.encodeComponent(doctorId)}/slots/',
        queryParameters: {'date': dateText},
      );
      return _asList(
        response.data,
        'slots',
      ).map((item) => SlotData.fromJson(_asMap(item, 'slot'), date)).toList();
    } on DioException catch (error) {
      throw ApiRequestException.fromDio(error);
    }
  }
}

class DoctorData {
  static Doctor fromJson(Map<String, dynamic> json) {
    final specialtyLabel = _string(json['specialty']);
    return Doctor(
      id: _string(json['id']),
      name: _string(json['name']),
      specialty: _parseSpecialty(specialtyLabel),
      specialtyLabel: specialtyLabel,
      qualifications: _string(json['qualifications']),
      experience: _integer(json['experience']),
      rating: _number(json['rating']),
      totalReviews: _integer(json['totalReviews']),
      consultationFee: _integer(json['consultationFee']),
      availableDays: _integerList(json['availableDays']),
      photoUrl: _optionalString(json['photoUrl']),
      hospital: _optionalString(json['hospital']),
      about: _optionalString(json['about']),
      languages: _stringList(json['languages']),
      isAvailableToday: _boolean(json['isAvailableToday']),
      isVerified: _boolean(json['isVerified']),
    );
  }
}

class SlotData {
  static TimeSlot fromJson(Map<String, dynamic> json, DateTime date) {
    final start = _time(json['startTime'], date);
    final end = _time(json['endTime'], date);
    return TimeSlot(
      id: _string(json['id']),
      startTime: start,
      endTime: end,
      isAvailable: _boolean(json['isAvailable']),
      range: _optionalString(json['timeRange']),
    );
  }
}

class ApiRequestException implements Exception {
  const ApiRequestException(this.message);

  final String message;

  factory ApiRequestException.fromDio(DioException error) {
    final data = error.response?.data;
    final message = _extractApiMessage(data);
    return ApiRequestException(message);
  }

  @override
  String toString() => message;
}

String _extractApiMessage(Object? data) {
  if (data is Map) {
    final nestedError = data['error'];
    if (nestedError is Map) {
      final nestedMessage = _optionalString(nestedError['message']);
      if (nestedMessage != null &&
          nestedMessage != 'Validation failed for the submitted data.') {
        return nestedMessage;
      }

      final details = nestedError['details'];
      final detailMessage = _extractDetailMessage(details);
      if (detailMessage != null) return detailMessage;
    }

    final topLevelMessage = _optionalString(data['detail'] ?? data['message']);
    if (topLevelMessage != null) return topLevelMessage;

    final directDetail = _extractDetailMessage(data);
    if (directDetail != null) return directDetail;
  }

  return 'The request could not be completed. Please try again.';
}

String? _extractDetailMessage(Object? details) {
  if (details is Map) {
    for (final value in details.values) {
      final message = _extractDetailMessage(value);
      if (message != null) return message;
    }
  } else if (details is List) {
    for (final value in details) {
      final message = _extractDetailMessage(value);
      if (message != null) return message;
    }
  } else if (details is String && details.trim().isNotEmpty) {
    return details.trim();
  }
  return null;
}

DoctorSpecialty _parseSpecialty(String value) {
  final normalized = value.toLowerCase();
  if (normalized.contains('cosmet')) return DoctorSpecialty.cosmetologist;
  if (normalized.contains('aesthet')) return DoctorSpecialty.aesthetician;
  if (normalized.contains('trich')) return DoctorSpecialty.trichologist;
  return DoctorSpecialty.dermatologist;
}

List<dynamic> _asList(Object? value, String label) {
  if (value is List) return value;
  throw FormatException('The $label response must be a JSON array.');
}

Map<String, dynamic> _asMap(Object? value, String label) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return Map<String, dynamic>.from(value);
  throw FormatException('The $label response must be a JSON object.');
}

String _string(Object? value) => value?.toString() ?? '';

String? _optionalString(Object? value) {
  if (value == null) return null;
  if (value is List) return value.map((item) => item.toString()).join(', ');
  final result = value.toString();
  return result.isEmpty ? null : result;
}

int _integer(Object? value) {
  if (value is num) return value.round();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

bool _boolean(Object? value) =>
    value == true || value == 1 || value?.toString().toLowerCase() == 'true';

List<int> _integerList(Object? value) {
  if (value is! List) return const [];
  return value.map(_integer).toList();
}

List<String> _stringList(Object? value) {
  if (value is! List) return const [];
  return value.map((item) => item.toString()).toList();
}

DateTime _time(Object? value, DateTime date) {
  if (value is DateTime) return value;
  final text = value?.toString() ?? '';
  final parsed = DateTime.tryParse(text);
  if (parsed != null) return parsed;
  final parts = text.split(':');
  if (parts.length >= 2) {
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1]) ?? 0;
    final second = parts.length > 2
        ? int.tryParse(parts[2].split('.').first) ?? 0
        : 0;
    return DateTime(date.year, date.month, date.day, hour, minute, second);
  }
  return date;
}
