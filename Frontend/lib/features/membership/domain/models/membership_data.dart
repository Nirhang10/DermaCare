class MembershipPlan {
  const MembershipPlan({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.pricePaisa,
    required this.currency,
    required this.durationDays,
    required this.consultationsIncluded,
    required this.checkInsIncluded,
    required this.features,
  });

  final String id;
  final String code;
  final String name;
  final String description;
  final int pricePaisa;
  final String currency;
  final int durationDays;
  final int consultationsIncluded;
  final int checkInsIncluded;
  final List<String> features;

  double get priceNpr => pricePaisa / 100;

  String get priceDisplay {
    final price = priceNpr == priceNpr.roundToDouble()
        ? priceNpr.toStringAsFixed(0)
        : priceNpr.toStringAsFixed(2);
    return '${currency.isEmpty ? 'NPR' : currency} $price';
  }

  factory MembershipPlan.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    return MembershipPlan(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      pricePaisa: _integer(json['price_paisa']),
      currency: json['currency']?.toString() ?? 'NPR',
      durationDays: _integer(json['duration_days']),
      consultationsIncluded: _integer(json['consultations_included']),
      checkInsIncluded: _integer(json['checkins_included']),
      features: rawFeatures is List
          ? rawFeatures.map((feature) => feature.toString()).toList()
          : const [],
    );
  }
}

class MembershipRecord {
  const MembershipRecord({
    required this.id,
    required this.plan,
    required this.status,
    required this.consultationsRemaining,
    required this.checkInsRemaining,
    required this.isCurrentlyActive,
    required this.autoRenew,
    this.startDate,
    this.endDate,
  });

  final String id;
  final MembershipPlan plan;
  final String status;
  final int consultationsRemaining;
  final int checkInsRemaining;
  final bool isCurrentlyActive;
  final bool autoRenew;
  final DateTime? startDate;
  final DateTime? endDate;

  factory MembershipRecord.fromJson(Map<String, dynamic> json) {
    final planData = json['plan'];
    if (planData is! Map) {
      throw const FormatException('Membership response has no plan.');
    }
    return MembershipRecord(
      id: json['id']?.toString() ?? '',
      plan: MembershipPlan.fromJson(Map<String, dynamic>.from(planData)),
      status: json['status']?.toString() ?? '',
      consultationsRemaining: _integer(json['consultations_remaining']),
      checkInsRemaining: _integer(json['checkins_remaining']),
      isCurrentlyActive: json['is_currently_active'] as bool? ?? false,
      autoRenew: json['auto_renew'] as bool? ?? false,
      startDate: DateTime.tryParse(json['start_date']?.toString() ?? ''),
      endDate: DateTime.tryParse(json['end_date']?.toString() ?? ''),
    );
  }
}

class PaymentCheckout {
  const PaymentCheckout({
    required this.paymentUrl,
    required this.attemptReference,
  });

  final String paymentUrl;
  final String attemptReference;
}

class MembershipPurchaseConfirmation {
  const MembershipPurchaseConfirmation({
    required this.membership,
    required this.amountPaisa,
    required this.gatewayTransactionId,
    required this.attemptReference,
  });

  final MembershipRecord membership;
  final int amountPaisa;
  final String? gatewayTransactionId;
  final String attemptReference;
}

int _integer(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}
