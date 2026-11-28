import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/models/progress_photo.dart';
import '../../domain/models/weekly_skin_check_in.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ProgressRepository(apiClient: ref.read(apiClientProvider));
});

class ProgressRepository {
  const ProgressRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<ProgressPhoto>> getPhotos() async {
    final response = await apiClient.get<dynamic>('/photos/');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected a progress photo array.');
    }

    final photos = data
        .map(
          (item) => ProgressPhoto.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    photos.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return photos;
  }

  Future<List<WeeklySkinCheckIn>> getWeeklyCheckIns() async {
    final response = await apiClient.get<dynamic>(
      '/prescriptions/check-ins/history/',
    );
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected a weekly check-in array.');
    }

    final checkIns = data
        .map(
          (item) => WeeklySkinCheckIn.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    checkIns.sort((a, b) => b.submittedAt.compareTo(a.submittedAt));
    return checkIns;
  }
}
