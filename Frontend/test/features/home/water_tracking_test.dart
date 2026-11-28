import 'package:derma_care/features/home/domain/models/water_tracking.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rejects a water tracking response without a server goal', () {
    expect(
      () => WaterTracking.fromJson({
        'date': '2026-11-20',
        'glassesCompleted': 2,
        'timestamps': [],
      }),
      throwsFormatException,
    );
  });
}
