import 'package:derma_care/features/membership/domain/models/membership_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses server plan and membership values', () {
    final plan = MembershipPlan.fromJson({
      'id': 'plan-1',
      'code': 'premium',
      'name': 'Premium Care',
      'description': 'Care plan',
      'price_paisa': 49900,
      'currency': 'NPR',
      'duration_days': 28,
      'consultations_included': 2,
      'checkins_included': 4,
      'features': ['Consultations', 'Photo check-ins'],
      'is_active': true,
    });
    final membership = MembershipRecord.fromJson({
      'id': 'membership-1',
      'plan': {
        'id': 'plan-1',
        'code': 'premium',
        'name': 'Premium Care',
        'description': 'Care plan',
        'price_paisa': 49900,
        'currency': 'NPR',
        'duration_days': 28,
        'consultations_included': 2,
        'checkins_included': 4,
        'features': ['Consultations', 'Photo check-ins'],
      },
      'status': 'active',
      'start_date': '2026-11-20T08:00:00Z',
      'end_date': '2026-12-18T08:00:00Z',
      'consultations_remaining': 2,
      'checkins_remaining': 4,
      'is_currently_active': true,
      'auto_renew': false,
    });

    expect(plan.name, 'Premium Care');
    expect(plan.priceDisplay, 'NPR 499');
    expect(plan.features, ['Consultations', 'Photo check-ins']);
    expect(membership.plan.code, 'premium');
    expect(membership.consultationsRemaining, 2);
    expect(membership.isCurrentlyActive, isTrue);
    expect(membership.endDate, DateTime.parse('2026-12-18T08:00:00Z'));
  });
}
