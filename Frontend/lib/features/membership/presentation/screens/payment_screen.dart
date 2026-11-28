import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../data/repositories/membership_repository.dart';
import '../../domain/models/membership_data.dart';

class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({required this.plan, super.key});

  final MembershipPlan plan;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  bool _isProcessing = false;
  String? _attemptReference;
  String? _paymentUrl;
  String? _error;

  Future<void> _startCheckout() async {
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    try {
      final repository = ref.read(membershipRepositoryProvider);
      final membership = await repository.selectPlan(widget.plan.code);
      final orderId = await repository.createPaymentOrder(membership.id);
      final checkout = await repository.initiateKhaltiCheckout(orderId);
      final paymentUri = Uri.tryParse(checkout.paymentUrl);
      if (paymentUri == null || !paymentUri.hasScheme) {
        throw const FormatException('The payment URL is invalid.');
      }

      setState(() => _attemptReference = checkout.attemptReference);
      final launched = await launchUrl(
        paymentUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw StateError('Could not open Khalti checkout.');
      }
      setState(() {
        _attemptReference = checkout.attemptReference;
        _paymentUrl = checkout.paymentUrl;
      });
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _reopenCheckout() async {
    final url = _paymentUrl;
    if (url == null) return;
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
    if (!launched && mounted) {
      setState(() => _error = 'Could not open Khalti checkout.');
    }
  }

  Future<void> _verifyPayment() async {
    final reference = _attemptReference;
    if (reference == null) return;
    setState(() {
      _isProcessing = true;
      _error = null;
    });
    try {
      final repository = ref.read(membershipRepositoryProvider);
      final result = await repository.verifyPayment(reference);
      if (result['is_verified'] != true) {
        throw StateError('The payment has not been verified yet.');
      }

      final membership = await repository.getCurrentMembership();
      if (membership == null || !membership.isCurrentlyActive) {
        throw StateError(
          'Payment was verified, but no active membership was returned.',
        );
      }
      final attemptData = result['attempt'];
      if (attemptData is! Map || attemptData['amount_paisa'] is! num) {
        throw const FormatException(
          'The verified payment response has no amount.',
        );
      }
      final attempt = Map<String, dynamic>.from(attemptData);

      if (!mounted) return;
      context.go(
        '/membership/success',
        extra: MembershipPurchaseConfirmation(
          membership: membership,
          amountPaisa: (attempt['amount_paisa'] as num).toInt(),
          gatewayTransactionId: attempt['gateway_transaction_id']?.toString(),
          attemptReference: reference,
        ),
      );
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Payment')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.md),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Order Summary', style: theme.textTheme.titleMedium),
                  const SizedBox(height: AppSpacing.md),
                  Text(widget.plan.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.xs),
                  Text(widget.plan.description),
                  const Divider(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total', style: theme.textTheme.titleMedium),
                      Text(
                        widget.plan.priceDisplay,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          Card(
            child: ListTile(
              leading: const Icon(Icons.account_balance_wallet_outlined),
              title: const Text('Khalti'),
              subtitle: const Text('Secure checkout through Khalti'),
            ),
          ),
          if (_attemptReference != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Complete the payment in Khalti, return here, then verify it.',
              style: theme.textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: _isProcessing ? null : _reopenCheckout,
              child: const Text('Open Khalti checkout again'),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              _error!,
              style: TextStyle(color: colorScheme.error),
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _isProcessing
                ? null
                : _attemptReference == null
                ? _startCheckout
                : _verifyPayment,
            child: _isProcessing
                ? const CircularProgressIndicator()
                : Text(
                    _attemptReference == null
                        ? 'Continue with Khalti'
                        : 'Verify Payment',
                  ),
          ),
        ],
      ),
    );
  }
}
