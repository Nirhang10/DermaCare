import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/local_storage_service.dart';
import '../../domain/models/hydration_profile.dart';
import '../../domain/models/lifestyle_profile.dart';
import '../../domain/models/onboarding_data.dart';
import '../../domain/models/skin_profile.dart';

part 'onboarding_provider.g.dart';

/// Onboarding state notifier
@Riverpod(keepAlive: true)
class Onboarding extends _$Onboarding {
  @override
  OnboardingData build() => const OnboardingData();

  /// Update skin profile
  void updateSkinProfile(SkinProfile profile) {
    state = state.copyWith(skinProfile: profile);
  }

  /// Update lifestyle profile
  void updateLifestyleProfile(LifestyleProfile profile) {
    state = state.copyWith(lifestyleProfile: profile);
  }

  /// Update hydration profile
  void updateHydrationProfile(HydrationProfile profile) {
    state = state.copyWith(hydrationProfile: profile);
  }

  /// Update medical history
  void updateMedicalHistory(MedicalHistory history) {
    state = state.copyWith(medicalHistory: history);
  }

  /// Give privacy consent
  void givePrivacyConsent() {
    state = state.copyWith(privacyConsentGiven: true);
  }

  /// Complete onboarding
  Future<void> complete(MedicalHistory medicalHistory) async {
    final skinProfile = state.skinProfile;
    final lifestyleProfile = state.lifestyleProfile;
    final hydrationProfile = state.hydrationProfile;
    if (skinProfile == null ||
        lifestyleProfile == null ||
        hydrationProfile == null) {
      throw StateError('Complete each onboarding step before continuing.');
    }

    final api = ref.read(apiClientProvider);
    await api.patch(
      '/profile/skin/',
      data: {
        'skin_type': skinProfile.skinType.name,
        'concerns': skinProfile.concerns
            .map((concern) => concern.name)
            .toList(),
        'goals': skinProfile.goals.map((goal) => goal.name).toList(),
        'conditions': medicalHistory.skinConditions
            .where((condition) => condition.name != 'none')
            .map((condition) => condition.name)
            .toList(),
        'allergies': medicalHistory.allergies
            .where((allergy) => allergy.name != 'none')
            .map((allergy) => allergy.displayName)
            .toList(),
        'current_medications': medicalHistory.currentMedications ?? '',
        'is_pregnant': medicalHistory.isPregnant,
        'is_breastfeeding': medicalHistory.isBreastfeeding,
        'additional_notes': medicalHistory.additionalNotes ?? '',
      },
    );
    await api.patch(
      '/profile/lifestyle/',
      data: {
        'sleep_hours': lifestyleProfile.sleepHours,
        'stress_level': lifestyleProfile.stressLevel.name,
        'activity_level': lifestyleProfile.activityLevel.name,
      },
    );
    await api.put(
      '/hydration/goal/',
      data: {'daily_goal_glasses': hydrationProfile.glassesPerDay},
    );
    await api.put(
      '/routines/reminders/',
      data: {'water_reminders_enabled': hydrationProfile.remindersEnabled},
    );

    // Save onboarding completion to local storage
    final localStorage = ref.read(localStorageServiceProvider);
    await localStorage.setOnboardingComplete(true);

    // Save privacy consent
    await localStorage.setPrivacyConsent(
      given: true,
      timestamp: DateTime.now(),
    );

    // Reset onboarding state
    state = const OnboardingData();
  }

  /// Complete onboarding (simpler version for complete screen)
  Future<void> completeOnboarding() async {
    final localStorage = ref.read(localStorageServiceProvider);
    await localStorage.setOnboardingComplete(true);
    state = const OnboardingData();
  }

  /// Reset onboarding (for testing)
  void reset() {
    state = const OnboardingData();
  }
}

/// Current onboarding step provider
@riverpod
class OnboardingStep extends _$OnboardingStep {
  @override
  int build() => 0;

  void nextStep() {
    if (state < 5) {
      state = state + 1;
    }
  }

  void previousStep() {
    if (state > 0) {
      state = state - 1;
    }
  }

  void goToStep(int step) {
    if (step >= 0 && step <= 5) {
      state = step;
    }
  }

  void reset() {
    state = 0;
  }
}
