import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure_simple.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/validators.dart';
import '../../../../core/widgets/buttons/primary_button.dart';
import '../../../../core/widgets/inputs/password_field.dart';
import '../../../auth/presentation/providers/auth_provider_simple.dart';

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _isLoading = false;
  String? _currentPasswordError;
  String? _newPasswordError;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final result = await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: _currentPasswordController.text,
          newPassword: _newPasswordController.text,
        );

    if (!mounted) return;

    switch (result) {
      case Success():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password changed successfully.')),
        );
        context.pop();
      case Error(failure: final failure):
        setState(() {
          _currentPasswordError = _detailMessage(
            failure.details?['current_password'],
          );
          _newPasswordError = _detailMessage(failure.details?['new_password']);
        });
        final message =
            _currentPasswordError ??
            _newPasswordError ??
            _readableError(failure);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
    if (mounted) setState(() => _isLoading = false);
  }

  String? _detailMessage(Object? value) {
    if (value is List && value.isNotEmpty) return value.first.toString();
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  String _readableError(Failure failure) {
    final details = failure.details;
    if (details != null) {
      for (final value in details.values) {
        final message = _detailMessage(value);
        if (message != null) return message;
      }
    }
    return failure.message;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PasswordField(
                  controller: _currentPasswordController,
                  label: 'Current password',
                  hint: 'Enter your current password',
                  enabled: !_isLoading,
                  validator: (value) =>
                      _currentPasswordError ??
                      Validators.required(value, 'Current password'),
                  onChanged: (_) {
                    if (_currentPasswordError != null) {
                      setState(() => _currentPasswordError = null);
                    }
                  },
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  controller: _newPasswordController,
                  label: 'New password',
                  enabled: !_isLoading,
                  validator: (value) =>
                      _newPasswordError ?? Validators.password(value),
                  onChanged: (_) {
                    if (_newPasswordError != null) {
                      setState(() => _newPasswordError = null);
                    }
                  },
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: AppSpacing.md),
                PasswordField(
                  controller: _confirmPasswordController,
                  label: 'Confirm new password',
                  hint: 'Re-enter your new password',
                  enabled: !_isLoading,
                  validator: (value) => Validators.confirmPassword(
                    value,
                    _newPasswordController.text,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _changePassword(),
                  autofillHints: const [AutofillHints.newPassword],
                ),
                const SizedBox(height: AppSpacing.lg),
                PrimaryButton(
                  label: 'Update Password',
                  isLoading: _isLoading,
                  isFullWidth: true,
                  onPressed: _isLoading ? null : _changePassword,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
