import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../domain/models/prescription.dart';

final prescriptionsRepositoryProvider = Provider<PrescriptionsRepository>((ref) {
  return PrescriptionsRepository(apiClient: ref.read(apiClientProvider));
});

class PrescriptionsRepository {
  const PrescriptionsRepository({required this.apiClient});

  final ApiClient apiClient;

  Future<List<Prescription>> getPrescriptions({
    PrescriptionStatus? status,
  }) async {
    final response = await apiClient.get<dynamic>('/prescriptions/');
    final data = response.data;
    if (data is! List) {
      throw const FormatException('Expected a prescription array.');
    }

    final prescriptions = data
        .map(
          (item) => Prescription.fromJson(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
    prescriptions.sort(
      (a, b) => b.prescribedDate.compareTo(a.prescribedDate),
    );
    if (status == null) return prescriptions;
    return prescriptions.where((item) => item.status == status).toList();
  }

  Future<Prescription> getPrescription(String id) async {
    final response = await apiClient.get<dynamic>('/prescriptions/$id/');
    final data = response.data;
    if (data is! Map) {
      throw const FormatException('Expected a prescription object.');
    }
    return Prescription.fromJson(Map<String, dynamic>.from(data));
  }
}
