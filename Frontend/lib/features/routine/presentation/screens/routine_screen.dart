import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/theme/app_spacing.dart';
import '../providers/routine_provider.dart';

class RoutineScreen extends ConsumerWidget {
  const RoutineScreen({super.key});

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
    final routineAsync = ref.watch(currentRoutineProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Skincare Routine')),
      body: routineAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text('Unable to load your routine: $error'),
          ),
        ),
        data: (routine) {
          final morning = routine.tasks
              .where((task) => task.period.toLowerCase() == 'morning')
              .toList();
          final evening = routine.tasks
              .where((task) => task.period.toLowerCase() == 'evening')
              .toList();
          final completed = routine.tasks
              .where((task) => task.isCompleted)
              .length;
          final total = routine.tasks.length;

          if (total == 0) {
            return const Center(
              child: Text('No routine has been assigned to your account yet.'),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(routine.title, style: theme.textTheme.titleMedium),
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(AppRadius.medium),
                        child: LinearProgressIndicator(
                          value: completed / total,
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text('$completed of $total steps completed'),
                      if (routine.disclaimer.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          routine.disclaimer,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (morning.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _RoutineSection(
                  title: 'Morning',
                  icon: Icons.wb_sunny_outlined,
                  tasks: morning,
                  onToggle: (task) => _toggleTask(context, ref, task),
                ),
              ],
              if (evening.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                _RoutineSection(
                  title: 'Evening',
                  icon: Icons.nightlight_outlined,
                  tasks: evening,
                  onToggle: (task) => _toggleTask(context, ref, task),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RoutineSection extends StatelessWidget {
  const _RoutineSection({
    required this.title,
    required this.icon,
    required this.tasks,
    required this.onToggle,
  });

  final String title;
  final IconData icon;
  final List<RoutineTaskData> tasks;
  final ValueChanged<RoutineTaskData> onToggle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary),
                const SizedBox(width: AppSpacing.sm),
                Expanded(child: Text(title, style: theme.textTheme.titleMedium)),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final task in tasks)
            CheckboxListTile(
              value: task.isCompleted,
              onChanged: (_) => onToggle(task),
              title: Text(task.stepName),
              subtitle: Text(
                [
                  task.instructions,
                  if (task.productType.isNotEmpty) task.productType,
                ].where((value) => value.isNotEmpty).join('\n'),
              ),
              secondary: const Icon(Icons.shopping_bag_outlined),
            ),
        ],
      ),
    );
  }
}
