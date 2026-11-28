import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/models/membership_data.dart';

final membershipRepositoryProvider = Provider<MembershipRepository>((ref) {
  return MembershipRepository(apiClient: ref.read(apiClientProvider));
});

final membershipPlansProvider = FutureProvider<List<MembershipPlan>>((ref) {
  return ref.read(membershipRepositoryProvider).getPlans();
});

final currentMembershipProvider = FutureProvider<MembershipRecord?>((ref) {
  return ref.read(membershipRepositoryProvider).getCurrentMembership();
});

class MembershipRepository {
  const MembershipRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<MembershipPlan>> getPlans() async {
    final response = await apiClient.getPublic<dynamic>('/memberships/plans/');
    if (response.data is! List) {
      throw const FormatException('Expected a membership plan array.');
    }
    return (response.data as List)
        .map(
          (item) =>
              MembershipPlan.fromJson(Map<String, dynamic>.from(item as Map)),
        )
        .toList();
  }

  Future<MembershipRecord?> getCurrentMembership() async {
    final response = await apiClient.get<dynamic>('/memberships/current/');
    final data = response.data;
    if (data is! Map || data['plan'] is! Map) return null;
    return MembershipRecord.fromJson(Map<String, dynamic>.from(data));
  }

  Future<MembershipRecord> selectPlan(String planCode) async {
    final response = await apiClient.post<dynamic>(
      '/memberships/select/',
      data: {'plan_code': planCode},
    );
    if (response.data is! Map) {
      throw const FormatException('Expected a selected membership object.');
    }
    return MembershipRecord.fromJson(
      Map<String, dynamic>.from(response.data as Map),
    );
  }

  Future<String> createPaymentOrder(String membershipId) async {
    final response = await apiClient.post<dynamic>(
      '/payments/orders/create/',
      data: {'membership_id': membershipId},
    );
    final data = response.data;
    if (data is! Map || data['id'] == null) {
      throw const FormatException('The payment order response has no ID.');
    }
    return data['id'].toString();
  }

  Future<PaymentCheckout> initiateKhaltiCheckout(String orderId) async {
    final response = await apiClient.post<dynamic>(
      '/payments/checkout/initiate/',
      data: {'order_id': orderId, 'gateway': 'khalti'},
    );
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('Expected a checkout response object.');
    }
    final paymentUrl = data['payment_url']?.toString();
    final reference = data['pidx']?.toString();
    if (paymentUrl == null ||
        paymentUrl.isEmpty ||
        reference == null ||
        reference.isEmpty) {
      throw const FormatException(
        'The checkout response is missing its payment URL or reference.',
      );
    }
    return PaymentCheckout(paymentUrl: paymentUrl, attemptReference: reference);
  }

  Future<Map<String, dynamic>> verifyPayment(String attemptReference) async {
    final response = await apiClient.post<dynamic>(
      '/payments/verify/',
      data: {'attempt_reference': attemptReference},
    );
    if (response.data is! Map) {
      throw const FormatException('Expected a payment verification response.');
    }
    return Map<String, dynamic>.from(response.data as Map);
  }
}
