/// Hydration profile captured during onboarding
class HydrationProfile {
  const HydrationProfile({
    required this.dailyGoalML,
    required this.remindersEnabled,
  });

  final int dailyGoalML;
  final bool remindersEnabled;

  /// Convert goal to number of glasses (250ml each)
  int get glassesPerDay {
    return (dailyGoalML / 250).ceil();
  }

  HydrationProfile copyWith({int? dailyGoalML, bool? remindersEnabled}) {
    return HydrationProfile(
      dailyGoalML: dailyGoalML ?? this.dailyGoalML,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
    );
  }
}
