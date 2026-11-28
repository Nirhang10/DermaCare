import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../data/repositories/progress_repository.dart';
import '../../domain/models/weekly_skin_check_in.dart';

class SkinLogsScreen extends ConsumerStatefulWidget {
  const SkinLogsScreen({super.key});

  @override
  ConsumerState<SkinLogsScreen> createState() => _SkinLogsScreenState();
}

class _SkinLogsScreenState extends ConsumerState<SkinLogsScreen> {
  List<WeeklySkinCheckIn>? _checkIns;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCheckIns();
  }

  Future<void> _loadCheckIns() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final checkIns = await ref
          .read(progressRepositoryProvider)
          .getWeeklyCheckIns();
      if (!mounted) return;
      setState(() {
        _checkIns = checkIns;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Unable to load weekly treatment check-ins. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Skin Journal & Check-ins')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.md),
              children: [
                Card(
                  color: colorScheme.secondaryContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: colorScheme.onSecondaryContainer,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            'Daily skin-journal entries are not supported yet. '
                            'This screen shows weekly treatment check-ins only.',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Weekly Treatment Check-ins',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                if (_errorMessage != null)
                  _LoadError(
                    message: _errorMessage!,
                    onRetry: _loadCheckIns,
                  )
                else if (_checkIns!.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xl,
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.event_note_outlined,
                          size: 56,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'No weekly check-ins yet',
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'Submitted treatment check-ins will appear here.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ..._checkIns!.map((checkIn) => _CheckInCard(checkIn: checkIn)),
              ],
            ),
    );
  }
}

class _CheckInCard extends StatelessWidget {
  const _CheckInCard({required this.checkIn});

  final WeeklySkinCheckIn checkIn;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final photos = [
      ('Front', checkIn.frontPhotoUrl),
      ('Left', checkIn.leftPhotoUrl),
      ('Right', checkIn.rightPhotoUrl),
    ].where((photo) => photo.$2 != null).toList();

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Week ${checkIn.weekNumber}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.small),
                  ),
                  child: Text(
                    checkIn.status.replaceAll('_', ' '),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Submitted ${_formatDate(checkIn.submittedAt)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (photos.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: photos.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: (context, index) {
                    final (label, url) = photos[index];
                    return SizedBox(
                      width: 100,
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(
                                AppRadius.small,
                              ),
                              child: Image.network(
                                url!,
                                width: 100,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    ColoredBox(
                                      color:
                                          colorScheme.surfaceContainerHighest,
                                      child: const Center(
                                        child: Icon(Icons.broken_image_outlined),
                                      ),
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(label, style: theme.textTheme.labelSmall),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
            if (checkIn.patientNote.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Your note', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(checkIn.patientNote, style: theme.textTheme.bodyMedium),
            ],
            if (checkIn.dermatologistFeedback.trim().isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Dermatologist feedback', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Text(
                checkIn.dermatologistFeedback,
                style: theme.textTheme.bodyMedium,
              ),
            ],
            if (checkIn.reviewedAt != null) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                'Reviewed ${_formatDate(checkIn.reviewedAt!)}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

String _formatDate(DateTime date) {
  return '${date.day}/${date.month}/${date.year}';
}
