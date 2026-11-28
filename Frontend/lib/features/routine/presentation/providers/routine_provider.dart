import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';

final currentRoutineProvider = FutureProvider<RoutineData>((ref) async {
  final response = await ref
      .read(apiClientProvider)
      .get<Map<String, dynamic>>('/routines/current/');
  final data = response.data;
  if (data == null) {
    throw StateError('The server returned no routine data.');
  }
  return RoutineData.fromJson(data);
});

class RoutineData {
  const RoutineData({
    required this.title,
    required this.disclaimer,
    required this.tasks,
  });

  final String title;
  final String disclaimer;
  final List<RoutineTaskData> tasks;

  factory RoutineData.fromJson(Map<String, dynamic> json) {
    return RoutineData(
      title: json['title']?.toString() ?? '',
      disclaimer: json['disclaimer']?.toString() ?? '',
      tasks: (json['tasks'] as List<dynamic>? ?? const [])
          .map(
            (task) => RoutineTaskData.fromJson(
              Map<String, dynamic>.from(task as Map),
            ),
          )
          .toList(),
    );
  }
}

class RoutineTaskData {
  const RoutineTaskData({
    required this.id,
    required this.period,
    required this.stepName,
    required this.instructions,
    required this.productType,
    required this.isCompleted,
  });

  final String id;
  final String period;
  final String stepName;
  final String instructions;
  final String productType;
  final bool isCompleted;

  factory RoutineTaskData.fromJson(Map<String, dynamic> json) {
    return RoutineTaskData(
      id: json['id']?.toString() ?? '',
      period: json['period']?.toString() ?? '',
      stepName: json['step_name']?.toString() ?? '',
      instructions: json['instructions']?.toString() ?? '',
      productType: json['product_type']?.toString() ?? '',
      isCompleted: json['is_completed'] as bool? ?? false,
    );
  }
}
