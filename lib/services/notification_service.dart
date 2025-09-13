// import 'package:flutter_local_notifications/flutter_local_notifications.dart';
//
// class NotificationService {
//   static final FlutterLocalNotificationsPlugin _notificationsPlugin =
//       FlutterLocalNotificationsPlugin();
//
//   static Future<void> initialize() async {
//     const AndroidInitializationSettings initializationSettingsAndroid =
//         AndroidInitializationSettings('@mipmap/ic_launcher');
//
//     const DarwinInitializationSettings initializationSettingsIOS =
//         DarwinInitializationSettings(
//             requestAlertPermission: true,
//             requestBadgePermission: true,
//             requestSoundPermission: true);
//
//     const InitializationSettings initializationSettings =
//         InitializationSettings(
//             android: initializationSettingsAndroid,
//             iOS: initializationSettingsIOS);
//
//     await _notificationsPlugin.initialize(initializationSettings);
//   }
//
//   static Future<void> showNotification({
//     required int id,
//     required String title,
//     required String body,
//   }) async {
//     const AndroidNotificationDetails androidPlatformChannelSpecifics =
//         AndroidNotificationDetails('bill_reminders', 'Bill Reminders',
//             channelDescription: 'Notifications for rent and bill reminders',
//             importance: Importance.max,
//             priority: Priority.high,
//             ticker: 'ticker');
//
//     const NotificationDetails platformChannelSpecifics =
//         NotificationDetails(android: androidPlatformChannelSpecifics);
//
//     await _notificationsPlugin.show(
//         id, title, body, platformChannelSpecifics);
//   }
//
//   static Future<void> showBillReminderNotification({
//     required String tenantName,
//     required double amount,
//     required DateTime dueDate,
//   }) async {
//     await showNotification(
//       id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
//       title: 'Bill Reminder',
//       body: 'Bill for $tenantName (₹${amount.toStringAsFixed(0)}) is due on ${dueDate.day}/${dueDate.month}',
//     );
//   }
//
//   static Future<void> showPaymentReceivedNotification({
//     required String tenantName,
//     required double amount,
//   }) async {
//     await showNotification(
//       id: DateTime.now().millisecondsSinceEpoch ~/ 1000,
//       title: 'Payment Received',
//       body: 'Payment of ₹${amount.toStringAsFixed(0)} received from $tenantName',
//     );
//   }
// }