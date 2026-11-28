import '../../../doctors/domain/models/doctor.dart';

/// Prescription status
enum PrescriptionStatus {
  active,
  completed,
  cancelled,
  expired,
  unknown;

  String get displayName {
    switch (this) {
      case PrescriptionStatus.active:
        return 'Active';
      case PrescriptionStatus.completed:
        return 'Completed';
      case PrescriptionStatus.cancelled:
        return 'Cancelled';
      case PrescriptionStatus.expired:
        return 'Expired';
      case PrescriptionStatus.unknown:
        return 'Unknown';
    }
  }

  static PrescriptionStatus fromJson(Object? value) {
    final normalized = value?.toString().toLowerCase();
    return PrescriptionStatus.values.firstWhere(
      (status) => status.name == normalized,
      orElse: () => PrescriptionStatus.unknown,
    );
  }
}

/// Medication in a prescription
class Medication {
  const Medication({
    required this.name,
    required this.dosage,
    required this.frequency,
    required this.duration,
    this.instructions,
    this.beforeMeal = false,
  });

  final String name;
  final String dosage;
  final String frequency; // e.g., "Twice daily", "Once at night"
  final String duration; // e.g., "7 days", "2 weeks"
  final String? instructions;
  final bool beforeMeal;

  factory Medication.fromJson(Map<String, dynamic> json) {
    return Medication(
      name: json['name']?.toString() ?? '',
      dosage: json['dosage']?.toString() ?? '',
      frequency: json['frequency']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '',
      instructions: _optionalString(json['instructions']),
      beforeMeal: json['beforeMeal'] as bool? ?? false,
    );
  }

  Medication copyWith({
    String? name,
    String? dosage,
    String? frequency,
    String? duration,
    String? instructions,
    bool? beforeMeal,
  }) {
    return Medication(
      name: name ?? this.name,
      dosage: dosage ?? this.dosage,
      frequency: frequency ?? this.frequency,
      duration: duration ?? this.duration,
      instructions: instructions ?? this.instructions,
      beforeMeal: beforeMeal ?? this.beforeMeal,
    );
  }
}

/// Prescription model
class Prescription {
  const Prescription({
    required this.id,
    required this.doctorId,
    required this.userId,
    required this.medications,
    required this.diagnosis,
    required this.prescribedDate,
    required this.status,
    this.doctor,
    this.notes,
    this.followUpDate,
    this.labTests,
    required this.version,
    required this.isPublished,
  });

  final String id;
  final String doctorId;
  final String userId;
  final List<Medication> medications;
  final String diagnosis;
  final DateTime prescribedDate;
  final PrescriptionStatus status;
  final Doctor? doctor;
  final String? notes;
  final DateTime? followUpDate;
  final List<String>? labTests;
  final int version;
  final bool isPublished;

  factory Prescription.fromJson(Map<String, dynamic> json) {
    final doctorJson = json['doctor'];
    final medicationsJson = json['medications'];
    final labTestsJson = json['labTests'];
    final followUpDateValue = json['followUpDate'];

    return Prescription(
      id: json['id']?.toString() ?? '',
      doctorId: json['doctorId']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      medications: medicationsJson is List
          ? medicationsJson
                .map(
                  (item) => Medication.fromJson(
                    Map<String, dynamic>.from(item as Map),
                  ),
                )
                .toList()
          : const [],
      diagnosis: json['diagnosis']?.toString() ?? '',
      prescribedDate: DateTime.parse(json['prescribedDate'].toString()),
      status: PrescriptionStatus.fromJson(json['status']),
      doctor: doctorJson is Map
          ? _doctorFromJson(Map<String, dynamic>.from(doctorJson))
          : null,
      notes: _optionalString(json['notes']),
      followUpDate: followUpDateValue == null
          ? null
          : DateTime.parse(followUpDateValue.toString()),
      labTests: labTestsJson is List
          ? labTestsJson.map((test) => test.toString()).toList()
          : const [],
      version: (json['version'] as num?)?.toInt() ?? 0,
      isPublished: json['isPublished'] as bool? ?? false,
    );
  }

  String get dateText {
    final now = DateTime.now();
    final diff = now.difference(prescribedDate).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (diff < 7) return '$diff days ago';
    if (diff < 30) return '${(diff / 7).floor()} weeks ago';
    return '${prescribedDate.day}/${prescribedDate.month}/${prescribedDate.year}';
  }

  bool get hasFollowUp => followUpDate != null;
  bool get isExpired => status == PrescriptionStatus.expired;

  Prescription copyWith({
    String? id,
    String? doctorId,
    String? userId,
    List<Medication>? medications,
    String? diagnosis,
    DateTime? prescribedDate,
    PrescriptionStatus? status,
    Doctor? doctor,
    String? notes,
    DateTime? followUpDate,
    List<String>? labTests,
    int? version,
    bool? isPublished,
  }) {
    return Prescription(
      id: id ?? this.id,
      doctorId: doctorId ?? this.doctorId,
      userId: userId ?? this.userId,
      medications: medications ?? this.medications,
      diagnosis: diagnosis ?? this.diagnosis,
      prescribedDate: prescribedDate ?? this.prescribedDate,
      status: status ?? this.status,
      doctor: doctor ?? this.doctor,
      notes: notes ?? this.notes,
      followUpDate: followUpDate ?? this.followUpDate,
      labTests: labTests ?? this.labTests,
      version: version ?? this.version,
      isPublished: isPublished ?? this.isPublished,
    );
  }
}

String? _optionalString(Object? value) {
  final stringValue = value?.toString();
  return stringValue == null || stringValue.isEmpty ? null : stringValue;
}

Doctor _doctorFromJson(Map<String, dynamic> json) {
  final specialtyName = json['specialty']?.toString().toLowerCase();
  final specialty = DoctorSpecialty.values.firstWhere(
    (value) => value.name == specialtyName,
    orElse: () =>
        throw FormatException('Unsupported doctor specialty: $specialtyName'),
  );
  final availableDays = json['availableDays'];
  final languages = json['languages'];

  return Doctor(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    specialty: specialty,
    qualifications: json['qualifications']?.toString() ?? '',
    experience: (json['experience'] as num?)?.toInt() ?? 0,
    rating: (json['rating'] as num?)?.toDouble() ?? 0,
    totalReviews: (json['totalReviews'] as num?)?.toInt() ?? 0,
    consultationFee: (json['consultationFee'] as num?)?.toInt() ?? 0,
    availableDays: availableDays is List
        ? availableDays.map((day) => (day as num).toInt()).toList()
        : const [],
    photoUrl: _optionalString(json['photoUrl']),
    hospital: _optionalString(json['hospital']),
    about: _optionalString(json['about']),
    languages: languages is List
        ? languages.map((language) => language.toString()).toList()
        : const [],
    isAvailableToday: json['isAvailableToday'] as bool? ?? false,
  );
}
