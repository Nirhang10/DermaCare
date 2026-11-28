class WeeklySkinCheckIn {
  const WeeklySkinCheckIn({
    required this.id,
    required this.weekNumber,
    required this.status,
    required this.frontPhotoUrl,
    required this.leftPhotoUrl,
    required this.rightPhotoUrl,
    required this.patientNote,
    required this.dermatologistFeedback,
    required this.reviewedAt,
    required this.submittedAt,
  });

  final String id;
  final int weekNumber;
  final String status;
  final String? frontPhotoUrl;
  final String? leftPhotoUrl;
  final String? rightPhotoUrl;
  final String patientNote;
  final String dermatologistFeedback;
  final DateTime? reviewedAt;
  final DateTime submittedAt;

  factory WeeklySkinCheckIn.fromJson(Map<String, dynamic> json) {
    final weekNumber = json['weekNumber'];
    return WeeklySkinCheckIn(
      id: json['id']?.toString() ?? '',
      weekNumber: weekNumber is num
          ? weekNumber.toInt()
          : int.parse(weekNumber.toString()),
      status: json['status']?.toString() ?? '',
      frontPhotoUrl: _optionalString(json['frontPhotoUrl']),
      leftPhotoUrl: _optionalString(json['leftPhotoUrl']),
      rightPhotoUrl: _optionalString(json['rightPhotoUrl']),
      patientNote: json['patientNote']?.toString() ?? '',
      dermatologistFeedback:
          json['dermatologistFeedback']?.toString() ?? '',
      reviewedAt: _optionalDate(json['reviewedAt']),
      submittedAt: DateTime.parse(json['submittedAt'].toString()),
    );
  }
}

String? _optionalString(Object? value) {
  final stringValue = value?.toString();
  return stringValue == null || stringValue.isEmpty ? null : stringValue;
}

DateTime? _optionalDate(Object? value) {
  return value == null ? null : DateTime.parse(value.toString());
}
