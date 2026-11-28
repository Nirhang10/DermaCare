import 'package:derma_care/features/notifications/domain/models/notification_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses notification status and timestamp from the API', () {
    final notification = NotificationItem.fromJson({
      'id': 'notification-1',
      'title': 'Appointment updated',
      'body': 'Your appointment was confirmed.',
      'type': 'appointment',
      'unread': true,
      'isRead': false,
      'data': {},
      'createdAt': '2026-11-20T08:00:00Z',
    });

    expect(notification.id, 'notification-1');
    expect(notification.isUnread, isTrue);
    expect(notification.icon, Icons.calendar_today);
    expect(notification.createdAt, DateTime.parse('2026-11-20T08:00:00Z'));
  });
}
