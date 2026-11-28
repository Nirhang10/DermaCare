import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../domain/models/membership_data.dart';

class PaymentSuccessScreen extends StatelessWidget {
  const PaymentSuccessScreen({required this.confirmation, super.key});

  final MembershipPurchaseConfirmation confirmation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final membership = confirmation.membership;
    final endDate = membership.endDate;
    final amount = confirmation.amountPaisa / 100;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.check_circle, size: 96, color: colorScheme.primary),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Payment Verified',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                membership.plan.name,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      _InfoRow(
                        label: 'Amount verified',
                        value:
                            '${membership.plan.currency} ${amount.toStringAsFixed(2)}',
                      ),
                      const Divider(height: AppSpacing.lg),
                      _InfoRow(
                        label: 'Membership status',
                        value: membership.status,
                      ),
                      if (endDate != null) ...[
                        const Divider(height: AppSpacing.lg),
                        _InfoRow(
                          label: 'Valid until',
                          value:
                              '${endDate.day}/${endDate.month}/${endDate.year}',
                        ),
                      ],
                      const Divider(height: AppSpacing.lg),
                      _InfoRow(
                        label: 'Transaction reference',
                        value:
                            confirmation.gatewayTransactionId ??
                            confirmation.attemptReference,
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Go to Home',
                onPressed: () => context.go('/home'),
                isFullWidth: true,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
