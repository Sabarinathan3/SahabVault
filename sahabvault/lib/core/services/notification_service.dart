import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'database_service.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(android: android, iOS: ios);

    await _plugin.initialize(
      settings: settings,
    );
    _initialized = true;
  }

  Future<void> checkAndSendExpiryAlerts() async {
    await init();

    final dbService = DatabaseService();
    final records = await dbService.getComplianceRecords();

    int notifId = 0;
    for (final record in records) {
      final expiryRaw = record['expiry_date'] as String?;
      if (expiryRaw == null) continue;

      final expiry = DateTime.parse(expiryRaw);
      final days = expiry.difference(DateTime.now()).inDays;
      final docName = (record['documents']?['file_name'] as String? ?? 'Document')
          .replaceAll('.enc', '');

      String? title;
      String? body;

      if (days < 0) {
        title = '⚠️ Document Expired';
        body = '$docName expired ${days.abs()} days ago. Renew immediately.';
      } else if (days == 0) {
        title = '🚨 Expiring Today!';
        body = '$docName expires TODAY. Take action now.';
      } else if (days <= 7) {
        title = '🔴 Urgent: Expiring Soon';
        body = '$docName expires in $days day${days == 1 ? '' : 's'}.';
      } else if (days <= 30) {
        title = '🟡 Expiry Reminder';
        body = '$docName expires in $days days. Plan your renewal.';
      }

      if (title != null && body != null) {
        await _plugin.show(
          id: notifId++,
          title: title,
          body: body,
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'sahab_vault_expiry',
              'Document Expiry Alerts',
              channelDescription: 'Alerts for documents nearing expiry',
              importance: Importance.high,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
        );
      }
    }
  }

  /// Schedule a daily check at app startup (call this from main.dart).
  Future<void> scheduleExpiryCheck() async {
    await init();
    // Immediate check on every app open — in production you'd use
    // flutter_local_notifications zonedSchedule for background scheduling.
    await checkAndSendExpiryAlerts();
  }
}
