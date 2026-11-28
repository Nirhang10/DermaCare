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
      final checkout = await repository.initiateEsewaCheckout(orderId);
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
        throw StateError('Could not open eSewa checkout.');
      }
      setState(() {
        _attemptReference = checkout.attemptReference;
        _paymentUrl = checkout.paymentUrl;
      });
    } catch (error) {
      if (mounted) {
        final message = membershipErrorMessage(error);
        setState(() => _error = message);
        await _showErrorDialog(message);
      }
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
      setState(() => _error = 'Could not open eSewa checkout.');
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
      if (mounted) {
        final message = membershipErrorMessage(error);
        setState(() => _error = message);
        await _showErrorDialog(message);
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _showErrorDialog(String message) async {
    final isSessionExpired = message.toLowerCase().contains(
      'session has expired',
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: Icon(
          isSessionExpired ? Icons.lock_outline : Icons.error_outline,
          color: Theme.of(dialogContext).colorScheme.error,
        ),
        title: Text(
          isSessionExpired ? 'Sign in Required' : 'Payment Could Not Start',
        ),
        content: Text(message, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              if (isSessionExpired) context.go('/login');
            },
            child: Text(isSessionExpired ? 'Sign In' : 'OK'),
          ),
        ],
      ),
    );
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
          const Card(
            child: ListTile(
              leading: Icon(Icons.account_balance_wallet_outlined),
              title: Text('eSewa test checkout'),
              subtitle: Text('Sandbox payment using the EPAYTEST merchant'),
            ),
          ),
          if (_attemptReference != null) ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Complete the payment in the eSewa test environment, return here, then verify it.',
              style: theme.textTheme.bodyMedium,
            ),
            TextButton(
              onPressed: _isProcessing ? null : _reopenCheckout,
              child: const Text('Open eSewa checkout again'),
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
                        ? 'Continue with eSewa'
                        : 'Verify Payment',
                  ),
          ),
        ],
      ),
    );
  }
}
