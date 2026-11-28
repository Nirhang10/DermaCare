import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/cards/standard_card.dart';
import '../../../routine/presentation/providers/routine_provider.dart';

class RoutineCard extends ConsumerWidget {
  const RoutineCard({super.key});

  Future<void> _toggleTask(
    BuildContext context,
    WidgetRef ref,
    RoutineTaskData task,
  ) async {
    try {
      await ref
          .read(apiClientProvider)
          .post<Map<String, dynamic>>('/routines/tasks/${task.id}/toggle/');
      ref.invalidate(currentRoutineProvider);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update routine step: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final routineAsync = ref.watch(currentRoutineProvider);

    return StandardCard(
      onTap: () => context.push('/routine'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.wb_sunny_outlined, color: colorScheme.secondary),
              const SizedBox(width: AppSpacing.sm),
              Text('Today\'s Routine', style: theme.textTheme.titleMedium),
              const Spacer(),
              Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: colorScheme.onSurfaceVariant,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          routineAsync.when(
            loading: () => const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => Text('Unable to load your routine: $error'),
            data: (routine) {
              if (routine.tasks.isEmpty) {
                return const Text('No routine has been assigned yet.');
              }
              final morning = routine.tasks
                  .where((task) => task.period.toLowerCase() == 'morning')
                  .toList();
              final evening = routine.tasks
                  .where((task) => task.period.toLowerCase() == 'evening')
                  .toList();

              return Column(
                children: [
                  if (morning.isNotEmpty)
                    _RoutineGroup(
                      time: 'Morning',
                      icon: Icons.wb_sunny,
                      tasks: morning,
                      onToggle: (task) => _toggleTask(context, ref, task),
                    ),
                  if (morning.isNotEmpty && evening.isNotEmpty)
                    const Divider(height: AppSpacing.lg),
                  if (evening.isNotEmpty)
                    _RoutineGroup(
                      time: 'Evening',
                      icon: Icons.nightlight_outlined,
                      tasks: evening,
                      onToggle: (task) => _toggleTask(context, ref, task),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => context.push('/routine'),
              child: const Text('View Full Routine'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoutineGroup extends StatelessWidget {
  const _RoutineGroup({
    required this.time,
    required this.icon,
    required this.tasks,
    required this.onToggle,
  });

  final String time;
  final IconData icon;
  final List<RoutineTaskData> tasks;
  final ValueChanged<RoutineTaskData> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final completed = tasks.where((task) => task.isCompleted).length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: AppSpacing.xs),
            Text(
              time,
              style: theme.textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const Spacer(),
            Text(
              '$completed/${tasks.length} done',
              style: theme.textTheme.bodySmall?.copyWith(
                color: completed == tasks.length
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: tasks
              .map(
                (task) => ActionChip(
                  onPressed: () => onToggle(task),
                  label: Text(task.stepName),
                  avatar: Icon(
                    task.isCompleted
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 16,
                  ),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: task.isCompleted
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainerHighest,
                  labelStyle: theme.textTheme.bodySmall?.copyWith(
                    color: task.isCompleted
                        ? colorScheme.onPrimaryContainer
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
