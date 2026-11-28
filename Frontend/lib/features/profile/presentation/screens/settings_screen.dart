import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failure_simple.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/services/notification_service.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/result.dart';
import '../../../../core/utils/constants.dart';
import '../../../auth/presentation/providers/auth_provider_simple.dart';

/// Settings screen
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = true;
  bool _emailNotifications = true;
  bool _pushNotifications = true;
  bool _appointmentReminders = true;
  bool _prescriptionReminders = true;
  bool _darkMode = false;
  bool _isDeletingAccount = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  void _loadSettings() {
    final storage = ref.read(localStorageServiceProvider);
    setState(() {
      _notificationsEnabled = storage.getBool(
        StorageKeys.notificationsEnabled,
        defaultValue: true,
      );
      _pushNotifications = storage.getBool(
        StorageKeys.pushNotificationsEnabled,
        defaultValue: true,
      );
      _emailNotifications = storage.getBool(
        StorageKeys.emailNotificationsEnabled,
        defaultValue: true,
      );
      _appointmentReminders = storage.getBool(
        StorageKeys.appointmentRemindersEnabled,
        defaultValue: true,
      );
      _prescriptionReminders = storage.getBool(
        StorageKeys.prescriptionRemindersEnabled,
        defaultValue: true,
      );
      _darkMode = storage.getDarkMode() ?? false;
    });
  }

  Future<void> _setNotificationPreference(String key, bool value) async {
    await ref.read(localStorageServiceProvider).setBool(key, value);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    await _setNotificationPreference(StorageKeys.notificationsEnabled, value);

    final notificationService = NotificationService();
    await notificationService.initialize();
    if (value) {
      await notificationService.scheduleWaterReminders();
    } else {
      await notificationService.cancelAllReminders();
    }

    try {
      await ref
          .read(apiClientProvider)
          .put<Map<String, dynamic>>(
            '/routines/reminders/',
            data: {'water_reminders_enabled': value},
          );
    } catch (_) {}

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          value ? 'Notifications enabled' : 'Notifications disabled',
        ),
      ),
    );
  }

  Future<void> _openPrivacySettings() async {
    final storage = ref.read(localStorageServiceProvider);
    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        var healthData = storage.getBool(
          StorageKeys.healthDataSharingEnabled,
          defaultValue: true,
        );
        var analytics = storage.getBool(
          StorageKeys.analyticsEnabled,
          defaultValue: false,
        );

        return StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: const Text('Privacy Settings'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Health data sharing'),
                  subtitle: const Text(
                    'Allow doctors and care features to use your health profile',
                  ),
                  value: healthData,
                  onChanged: (value) {
                    setDialogState(() => healthData = value);
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Anonymous analytics'),
                  subtitle: const Text(
                    'Help improve app reliability and features',
                  ),
                  value: analytics,
                  onChanged: (value) {
                    setDialogState(() => analytics = value);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  await storage.setBool(
                    StorageKeys.healthDataSharingEnabled,
                    healthData,
                  );
                  await storage.setBool(
                    StorageKeys.analyticsEnabled,
                    analytics,
                  );
                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }
                },
                child: const Text('Save'),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openDataStorage() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear App Data'),
        content: const Text(
          'This removes local preferences and signs you out. Your server account and medical records are not deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Clear & Sign Out'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;

    await ref.read(localStorageServiceProvider).clearAll();
    await ref.read(secureStorageServiceProvider).clearAll();
    if (!mounted) return;
    context.go('/login');
  }

  Future<void> _deleteAccount() async {
    final password = await showDialog<String>(
      context: context,
      builder: (context) => const _DeleteAccountDialog(),
    );
    if (password == null || !mounted) return;

    setState(() => _isDeletingAccount = true);
    final result = await ref
        .read(authProvider.notifier)
        .deleteAccount(password);

    if (!mounted) return;
    setState(() => _isDeletingAccount = false);

    switch (result) {
      case Success():
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your account has been deleted.')),
        );
        context.go('/login');
      case Error(failure: final failure):
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_readableError(failure)),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
    }
  }

  String _readableError(Failure failure) {
    final details = failure.details;
    if (details != null) {
      for (final field in ['password', 'current_password']) {
        final value = details[field];
        if (value is List && value.isNotEmpty) return value.first.toString();
        if (value is String && value.isNotEmpty) return value;
      }
    }
    return failure.message;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const _SectionHeader(title: 'Notifications'),
          SwitchListTile(
            title: const Text('Enable Notifications'),
            subtitle: const Text('Receive app notifications'),
            value: _notificationsEnabled,
            onChanged: _toggleNotifications,
          ),
          if (_notificationsEnabled) ...[
            SwitchListTile(
              title: const Text('Push Notifications'),
              value: _pushNotifications,
              onChanged: (value) async {
                setState(() => _pushNotifications = value);
                await _setNotificationPreference(
                  StorageKeys.pushNotificationsEnabled,
                  value,
                );
                if (!value) {
                  await NotificationService().cancelAllReminders();
                } else {
                  await NotificationService().initialize();
                  await NotificationService().scheduleWaterReminders();
                }
              },
            ),
            SwitchListTile(
              title: const Text('Email Notifications'),
              value: _emailNotifications,
              onChanged: (value) async {
                setState(() => _emailNotifications = value);
                await _setNotificationPreference(
                  StorageKeys.emailNotificationsEnabled,
                  value,
                );
              },
            ),
            SwitchListTile(
              title: const Text('Appointment Reminders'),
              value: _appointmentReminders,
              onChanged: (value) async {
                setState(() => _appointmentReminders = value);
                await _setNotificationPreference(
                  StorageKeys.appointmentRemindersEnabled,
                  value,
                );
              },
            ),
            SwitchListTile(
              title: const Text('Prescription Reminders'),
              value: _prescriptionReminders,
              onChanged: (value) async {
                setState(() => _prescriptionReminders = value);
                await _setNotificationPreference(
                  StorageKeys.prescriptionRemindersEnabled,
                  value,
                );
              },
            ),
          ],
          const Divider(),

          const _SectionHeader(title: 'Appearance'),
          SwitchListTile(
            title: const Text('Dark Mode'),
            subtitle: const Text('Use dark theme'),
            value: _darkMode,
            onChanged: (value) async {
              setState(() => _darkMode = value);
              await ref.read(localStorageServiceProvider).setDarkMode(value);
              ref.read(themeModeProvider.notifier).setDarkMode(value);
            },
          ),
          const Divider(),

          const _SectionHeader(title: 'Privacy'),
          ListTile(
            title: const Text('Privacy Settings'),
            subtitle: const Text('Manage your privacy preferences'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openPrivacySettings,
          ),
          ListTile(
            title: const Text('Data & Storage'),
            subtitle: const Text('Manage app data'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _openDataStorage,
          ),
          const Divider(),

          const _SectionHeader(title: 'Account'),
          ListTile(
            title: const Text('Change Password'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _isDeletingAccount
                ? null
                : () => context.push('/profile/change-password'),
          ),
          ListTile(
            title: const Text('Delete Account'),
            subtitle: const Text('Permanently delete your account'),
            trailing: const Icon(Icons.chevron_right),
            textColor: theme.colorScheme.error,
            onTap: _isDeletingAccount ? null : _deleteAccount,
          ),
        ],
      ),
    );
  }
}

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Delete Account'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'This permanently deletes your account and its data. Enter your password to confirm.',
            ),
            const SizedBox(height: AppSpacing.md),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Current password',
                suffixIcon: IconButton(
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                ),
              ),
              validator: (value) => value == null || value.isEmpty
                  ? 'Enter your current password'
                  : null,
              onFieldSubmitted: (_) => _confirm(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: _confirm,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: const Text('Delete'),
        ),
      ],
    );
  }

  void _confirm() {
    if (_formKey.currentState!.validate()) {
      Navigator.pop(context, _passwordController.text);
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.bold,
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}
