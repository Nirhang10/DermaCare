import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:dio/dio.dart';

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

  Future<PaymentCheckout> initiateEsewaCheckout(String orderId) async {
    final response = await apiClient.post<dynamic>(
      '/payments/checkout/initiate/',
      data: {'order_id': orderId, 'gateway': 'esewa'},
    );
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('Expected a checkout response object.');
    }
    final checkoutUrl = data['checkout_url']?.toString();
    final reference = data['transaction_uuid']?.toString();
    if (checkoutUrl == null ||
        checkoutUrl.isEmpty ||
        reference == null ||
        reference.isEmpty) {
      throw const FormatException(
        'The eSewa checkout response is missing its URL or transaction reference.',
      );
    }
    return PaymentCheckout(paymentUrl: checkoutUrl, attemptReference: reference);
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

String membershipErrorMessage(Object error) {
  if (error is DioException) {
    final data = error.response?.data;
    if (data is Map) {
      final nestedError = data['error'];
      if (nestedError is Map) {
        final message = nestedError['message']?.toString();
        if (message != null &&
            message != 'Validation failed for the submitted data.') {
          return message;
        }
        final details = nestedError['details'];
        final detail = _firstDetailMessage(details);
        if (detail != null) return detail;
      }
      final detail = data['detail']?.toString();
      if (detail != null && detail.isNotEmpty) return detail;
    }
  }
  return error.toString();
}

String? _firstDetailMessage(Object? details) {
  if (details is Map) {
    for (final value in details.values) {
      final message = _firstDetailMessage(value);
      if (message != null) return message;
    }
  } else if (details is List) {
    for (final value in details) {
      final message = _firstDetailMessage(value);
      if (message != null) return message;
    }
  } else if (details is String && details.trim().isNotEmpty) {
    return details.trim();
  }
  return null;
}
