import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:derma_care/features/doctors/domain/models/appointment.dart';
import 'package:derma_care/features/doctors/presentation/screens/appointment_confirmation_screen.dart';

void main() {
  testWidgets('confirmation screen remains scrollable on a short viewport', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 600));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        home: AppointmentConfirmationScreen(
          appointment: Appointment(
            id: 'appointment-1',
            doctorId: 'doctor-1',
            userId: 'user-1',
            dateTime: DateTime(2026, 11, 29, 8, 15),
            type: AppointmentType.video,
            status: AppointmentStatus.confirmed,
            fee: 2000,
            meetingLink: 'room-channel',
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Appointment Confirmed!'), findsOneWidget);
    expect(find.text('View My Appointments'), findsOneWidget);
  });
}
