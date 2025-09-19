import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'database_helper.dart';

class NotificationHelper {
  static final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  // Initialize the notification plugin
  static Future<void> initialize() async {
    // Initialize the timezone package
    tz.initializeTimeZones();
    final String timeZoneName = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(timeZoneName));

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initializationSettings =
        InitializationSettings(android: initializationSettingsAndroid);

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);
    await requestNotificationPermissions();
    await _rescheduleAllBookingNotifications(showPastTodayOnBoot: false);
  }

  // Function to show a notification at the exact check-in date & time
  static Future<void> showBookingNotification(int id, DateTime checkInDate, {String? checkInTime}) async {
    String formattedDate = DateFormat('yyyy-MM-dd').format(checkInDate);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'hotel_booking_channel_id',
      'Hotel Booking Notifications',
      channelDescription: 'Notification for hotel booking reminder',
      importance: Importance.high,
      priority: Priority.high,
      showWhen: false,
    );

    const NotificationDetails platformDetails = NotificationDetails(
      android: androidDetails,
    );

    final scheduledAt = _getScheduledDateTime(checkInDate, timeString: checkInTime);
    final now = tz.TZDateTime.now(tz.local);
    if (scheduledAt.isBefore(now)) {
      // Do not schedule if the time has already passed
      return;
    }

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      'Hotel Booking Reminder',
      'Check who needs to pay the remaining amount today ($formattedDate).',
      scheduledAt,
      platformDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> cancelBookingNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }

  // Build the scheduled tz time using provided time string; fallback to 9:00 if unparsable/empty
  static tz.TZDateTime _getScheduledDateTime(DateTime date, {String? timeString}) {
    int hour = 9;
    int minute = 0;

    if (timeString != null && timeString.trim().isNotEmpty) {
      final normalized = _normalizeTimeString(timeString);
      final candidates = <String>['h:mm a', 'hh:mm a', 'H:mm', 'HH:mm'];
      for (final pattern in candidates) {
        try {
          final dt = DateFormat(pattern).parseStrict(normalized);
          hour = dt.hour;
          minute = dt.minute;
          break;
        } catch (_) {
          // try next pattern
        }
      }
    }

    return tz.TZDateTime.local(date.year, date.month, date.day, hour, minute);
  }

  // Normalize time strings from TimeOfDay.format across locales (remove NBSPs, collapse spaces, remove dots)
  static String _normalizeTimeString(String input) {
    String s = input
        .replaceAll('\u202F', ' ') // narrow no-break space
        .replaceAll('\u00A0', ' ') // no-break space
        .replaceAll('.', '');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  // Request notification permission (Android 13+)
  static Future<void> requestNotificationPermissions() async {
    final status = await Permission.notification.request();
    if (status.isGranted) {
      print("Notification permission granted!");
    } else {
      print("Notification permission denied.");
    }
  }

  // Reschedule pending notifications for future bookings on app start
  static Future<void> _rescheduleAllBookingNotifications({required bool showPastTodayOnBoot}) async {
    try {
      final bookings = await DatabaseHelper.instance.fetchAllBookings();
      final now = tz.TZDateTime.now(tz.local);
      final pending = await flutterLocalNotificationsPlugin.pendingNotificationRequests();
      final existingIds = pending.map((e) => e.id).toSet();

      for (final booking in bookings) {
        if (!booking.isAdvancePaid) continue;
        if (booking.id == null) continue;

        DateTime checkInDate;
        try {
          checkInDate = DateFormat('yyyy-MM-dd').parse(booking.checkInDate);
        } catch (_) {
          continue;
        }

        final scheduledAt = _getScheduledDateTime(checkInDate, timeString: booking.checkInTime);
        if (existingIds.contains(booking.id)) continue;

        // If boot-triggered and it's today but already past the scheduled time, show immediately
        final isSameDayAsToday = checkInDate.year == now.year && checkInDate.month == now.month && checkInDate.day == now.day;
        if (scheduledAt.isBefore(now)) {
          if (showPastTodayOnBoot && isSameDayAsToday) {
            final formattedDate = DateFormat('yyyy-MM-dd').format(checkInDate);
            const androidDetails = AndroidNotificationDetails(
              'hotel_booking_channel_id',
              'Hotel Booking Notifications',
              channelDescription: 'Notification for hotel booking reminder',
              importance: Importance.high,
              priority: Priority.high,
              showWhen: false,
            );
            const platformDetails = NotificationDetails(android: androidDetails);
            await flutterLocalNotificationsPlugin.show(
              booking.id!,
              'Hotel Booking Reminder',
              'Check who needs to pay the remaining amount today ($formattedDate).',
              platformDetails,
            );
          }
          continue;
        }

        await showBookingNotification(booking.id!, checkInDate);
      }
    } catch (e) {
      print('Error rescheduling notifications: $e');
    }
  }

  // Entry point for boot receiver to reschedule reminders without opening the app
  @pragma('vm:entry-point')
  static Future<void> rescheduleNotificationsOnBoot() async {
    try {
      tz.initializeTimeZones();
      final String timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));

      const AndroidInitializationSettings initializationSettingsAndroid =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const InitializationSettings initializationSettings =
          InitializationSettings(android: initializationSettingsAndroid);

      await flutterLocalNotificationsPlugin.initialize(initializationSettings);

      await _rescheduleAllBookingNotifications(showPastTodayOnBoot: true);
    } catch (e) {
      print('Boot reschedule failed: $e');
    }
  }
}

// Top-level entrypoint used by BootReceiver to run headless
@pragma('vm:entry-point')
Future<void> rescheduleNotificationsOnBoot() async {
  await NotificationHelper.rescheduleNotificationsOnBoot();
}
