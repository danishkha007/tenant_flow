import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/foundation.dart';
import '../models/bill.dart';
import '../models/tenant.dart';

class NotificationService extends ChangeNotifier {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
  FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  List<NotificationItem> _notifications = [];
  bool _permissionGranted = false;

  // Getters
  bool get initialized => _initialized;
  List<NotificationItem> get notifications => List.unmodifiable(_notifications);
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get permissionGranted => _permissionGranted;

  Future<bool> initialize() async {
    if (_initialized) return true;

    try {
      // Initialize timezone
      tz.initializeTimeZones();

      // Request permissions
      await _requestPermissions();

      // Android initialization
      const AndroidInitializationSettings initializationSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS initialization
      const DarwinInitializationSettings initializationSettingsIOS =
      DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        requestCriticalPermission: false,
      );

      const InitializationSettings initializationSettings =
      InitializationSettings(
        android: initializationSettingsAndroid,
        iOS: initializationSettingsIOS,
      );

      final bool? initialized = await _notificationsPlugin.initialize(
        initializationSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      _initialized = initialized ?? false;
      if (_initialized) {
        print('Notification service initialized successfully');
        await _loadNotifications();
      }

      return _initialized;
    } catch (e) {
      print('Error initializing notification service: $e');
      return false;
    }
  }

  Future<void> _requestPermissions() async {
    try {
      // Request notification permission
      final status = await Permission.notification.request();
      _permissionGranted = status.isGranted;

      // Request exact alarm permission for Android 12+
      if (defaultTargetPlatform == TargetPlatform.android) {
        await Permission.scheduleExactAlarm.request();
      }

      notifyListeners();
    } catch (e) {
      print('Error requesting permissions: $e');
    }
  }

  void _onNotificationTapped(NotificationResponse response) {
    print('Notification tapped: ${response.payload}');

    // Find and mark notification as read
    final notification = _notifications.firstWhere(
          (n) => n.id.toString() == response.payload,
      orElse: () => NotificationItem(
        id: -1, title: '', body: '', type: NotificationType.general,
      ),
    );

    if (notification.id != -1) {
      markAsRead(notification.id);
    }

    // Handle navigation based on notification type
    _handleNotificationNavigation(response.payload ?? '');
  }

  void _handleNotificationNavigation(String payload) {
    // You can implement navigation logic here
    // For now, we'll just print the payload
    print('Handling navigation for: $payload');
  }

  Future<void> _loadNotifications() async {
    // Load notifications from persistent storage if needed
    // For now, we'll keep them in memory
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    NotificationType type = NotificationType.general,
    String? payload,
    bool sound = true,
    NotificationPriority priority = NotificationPriority.defaultPriority,
  }) async {
    if (!_initialized || !_permissionGranted) return;

    try {
      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _getChannelId(type),
        _getChannelName(type),
        channelDescription: _getChannelDescription(type),
        importance: _getImportance(priority),
        priority: _getPriority(priority),
        playSound: sound,
        icon: '@mipmap/ic_launcher',
        color: Color(_getNotificationColor(type)),
        ticker: title,
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.show(id, title, body, details, payload: payload);

      // Add to local notifications list
      _addNotification(NotificationItem(
        id: id,
        title: title,
        body: body,
        type: type,
        timestamp: DateTime.now(),
        payload: payload,
      ));

      print('Notification shown: $title');
    } catch (e) {
      print('Error showing notification: $e');
    }
  }

  Future<void> scheduleNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    NotificationType type = NotificationType.general,
    String? payload,
    bool sound = true,
  }) async {
    if (!_initialized || !_permissionGranted) return;

    try {
      final tz.TZDateTime tzDateTime = tz.TZDateTime.from(scheduledDate, tz.local);

      final AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        _getChannelId(type),
        _getChannelName(type),
        channelDescription: _getChannelDescription(type),
        importance: Importance.high,
        priority: Priority.high,
        playSound: sound,
        icon: '@mipmap/ic_launcher',
        color: Color(_getNotificationColor(type)),
      );

      const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final NotificationDetails details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tzDateTime,
        details,
        payload: payload,
        uiLocalNotificationDateInterpretation:
        UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        androidScheduleMode: AndroidScheduleMode.exact,
      );

      print('Notification scheduled for: $scheduledDate');
    } catch (e) {
      print('Error scheduling notification: $e');
    }
  }

  // Bill-related notifications
  Future<void> showBillReminderNotification({
    required Bill bill,
    required Tenant tenant,
  }) async {
    final daysUntilDue = bill.dueDate.difference(DateTime.now()).inDays;
    final title = daysUntilDue <= 0
        ? 'Overdue Bill - ${tenant.name}'
        : 'Bill Due Soon - ${tenant.name}';

    final body = daysUntilDue <= 0
        ? 'Bill for ${bill.billMonth} is overdue by ${-daysUntilDue} days. Amount: ₹${bill.totalAmount.toStringAsFixed(0)}'
        : 'Bill for ${bill.billMonth} is due in $daysUntilDue days. Amount: ₹${bill.totalAmount.toStringAsFixed(0)}';

    await showNotification(
      id: bill.hashCode,
      title: title,
      body: body,
      type: daysUntilDue <= 0 ? NotificationType.overdue : NotificationType.reminder,
      payload: 'bill:${bill.id}',
      priority: daysUntilDue <= 0
          ? NotificationPriority.high
          : NotificationPriority.defaultPriority,
    );
  }

  Future<void> showPaymentReceivedNotification({
    required Bill bill,
    required Tenant tenant,
  }) async {
    await showNotification(
      id: DateTime.now().millisecondsSinceEpoch,
      title: 'Payment Received',
      body: 'Payment of ₹${bill.paidAmount?.toStringAsFixed(0) ?? bill.totalAmount.toStringAsFixed(0)} received from ${tenant.name}',
      type: NotificationType.payment,
      payload: 'bill:${bill.id}',
    );
  }

  Future<void> showRevenueUpdateNotification({
    required double totalRevenue,
    required String period,
  }) async {
    await showNotification(
      id: 'revenue_${period.replaceAll(' ', '_')}'.hashCode,
      title: 'Revenue Update',
      body: 'Total revenue for $period: ₹${totalRevenue.toStringAsFixed(0)}',
      type: NotificationType.revenue,
      payload: 'revenue:$period',
    );
  }

  // Schedule recurring overdue reminders
  Future<void> scheduleOverdueBillReminders(List<Bill> overdueBills, List<Tenant> tenants) async {
    for (final bill in overdueBills) {
      try {
        final tenant = tenants.firstWhere((t) => t.id == bill.tenantId);

        // Schedule notification for next day
        final reminderDate = DateTime.now().add(const Duration(days: 1));

        await scheduleNotification(
          id: 'overdue_${bill.id}'.hashCode,
          title: 'Overdue Bill Reminder',
          body: '${tenant.name} - Bill for ${bill.billMonth} is overdue. Amount: ₹${bill.totalAmount.toStringAsFixed(0)}',
          scheduledDate: reminderDate,
          type: NotificationType.overdue,
          payload: 'bill:${bill.id}',
        );
      } catch (e) {
        print('Error scheduling overdue reminder: $e');
      }
    }
  }

  // Cancel notification
  Future<void> cancelNotification(int id) async {
    try {
      await _notificationsPlugin.cancel(id);
    } catch (e) {
      print('Error canceling notification: $e');
    }
  }

  // Cancel all notifications
  Future<void> cancelAllNotifications() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      print('Error canceling all notifications: $e');
    }
  }

  // Helper methods
  String _getChannelId(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return 'overdue_bills';
      case NotificationType.reminder:
        return 'bill_reminders';
      case NotificationType.payment:
        return 'payments';
      case NotificationType.revenue:
        return 'revenue_updates';
      default:
        return 'general';
    }
  }

  String _getChannelName(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return 'Overdue Bills';
      case NotificationType.reminder:
        return 'Bill Reminders';
      case NotificationType.payment:
        return 'Payment Notifications';
      case NotificationType.revenue:
        return 'Revenue Updates';
      default:
        return 'General Notifications';
    }
  }

  String _getChannelDescription(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return 'Notifications for overdue bills';
      case NotificationType.reminder:
        return 'Reminders for upcoming bill due dates';
      case NotificationType.payment:
        return 'Notifications when payments are received';
      case NotificationType.revenue:
        return 'Updates about revenue and income';
      default:
        return 'General app notifications';
    }
  }

  Importance _getImportance(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Importance.low;
      case NotificationPriority.high:
        return Importance.high;
      case NotificationPriority.max:
        return Importance.max;
      default:
        return Importance.defaultImportance;
    }
  }

  Priority _getPriority(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Priority.low;
      case NotificationPriority.high:
        return Priority.high;
      case NotificationPriority.max:
        return Priority.max;
      default:
        return Priority.defaultPriority;
    }
  }

  int _getNotificationColor(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return 0xFFEF4444; // Red
      case NotificationType.reminder:
        return 0xFFF59E0B; // Orange
      case NotificationType.payment:
        return 0xFF10B981; // Green
      case NotificationType.revenue:
        return 0xFF2563EB; // Blue
      default:
        return 0xFF2563EB;
    }
  }

  void _addNotification(NotificationItem notification) {
    _notifications.insert(0, notification); // Add to beginning

    // Keep only last 100 notifications
    if (_notifications.length > 100) {
      _notifications = _notifications.take(100).toList();
    }

    notifyListeners();
  }

  void markAsRead(int notificationId) {
    final index = _notifications.indexWhere((n) => n.id == notificationId);
    if (index != -1) {
      _notifications[index] = _notifications[index].copyWith(isRead: true);
      notifyListeners();
    }
  }

  void markAllAsRead() {
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
  }

  void clearNotification(int notificationId) {
    _notifications.removeWhere((n) => n.id == notificationId);
    notifyListeners();
  }

  void clearAllNotifications() {
    _notifications.clear();
    notifyListeners();
  }
}

// Notification models and enums
enum NotificationType {
  general,
  reminder,
  overdue,
  payment,
  revenue,
}

enum NotificationPriority {
  low,
  defaultPriority,
  high,
  max,
}

class NotificationItem {
  final int id;
  final String title;
  final String body;
  final NotificationType type;
  final DateTime timestamp;
  final String? payload;
  final bool isRead;

  NotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.type,
    DateTime? timestamp,
    this.payload,
    this.isRead = false,
  }) : timestamp = timestamp ?? DateTime.now();

  NotificationItem copyWith({
    int? id,
    String? title,
    String? body,
    NotificationType? type,
    DateTime? timestamp,
    String? payload,
    bool? isRead,
  }) {
    return NotificationItem(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      payload: payload ?? this.payload,
      isRead: isRead ?? this.isRead,
    );
  }
}