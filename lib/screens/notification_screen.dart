import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/notification_service.dart';
import '../screens/templates/templates.dart';

class NotificationScreen extends StatefulWidget {
  @override
  _NotificationScreenState createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final List<String> _tabs = ['All', 'Unread', 'Reminders', 'Payments'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        elevation: 0,
        actions: [
          Consumer<NotificationService>(
            builder: (context, notificationService, child) {
              if (notificationService.notifications.isEmpty) {
                return const SizedBox.shrink();
              }

              return PopupMenuButton<String>(
                onSelected: (value) async {
                  switch (value) {
                    case 'mark_all_read':
                      notificationService.markAllAsRead();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('All notifications marked as read'),
                          backgroundColor: Colors.green,
                        ),
                      );
                      break;
                    case 'clear_all':
                      await _showClearAllDialog(notificationService);
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'mark_all_read',
                    child: Row(
                      children: [
                        Icon(Icons.mark_email_read, size: 18),
                        SizedBox(width: 8),
                        Text('Mark All as Read'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'clear_all',
                    child: Row(
                      children: [
                        Icon(Icons.clear_all, size: 18, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Clear All', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: _tabs.map((tab) => Tab(text: tab)).toList(),
          indicatorColor: Theme.of(context).primaryColor,
          labelColor: Theme.of(context).primaryColor,
          unselectedLabelColor: Colors.grey[600],
        ),
      ),
      body: Consumer<NotificationService>(
        builder: (context, notificationService, child) {
          if (!notificationService.permissionGranted) {
            return _buildPermissionDeniedView(notificationService);
          }

          if (notificationService.notifications.isEmpty) {
            return _buildEmptyView();
          }

          return TabBarView(
            controller: _tabController,
            children: [
              _buildNotificationList(notificationService.notifications),
              _buildNotificationList(
                notificationService.notifications.where((n) => !n.isRead).toList(),
              ),
              _buildNotificationList(
                notificationService.notifications
                    .where((n) => n.type == NotificationType.reminder ||
                    n.type == NotificationType.overdue)
                    .toList(),
              ),
              _buildNotificationList(
                notificationService.notifications
                    .where((n) => n.type == NotificationType.payment ||
                    n.type == NotificationType.revenue)
                    .toList(),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPermissionDeniedView(NotificationService notificationService) {
    return EmptyState(
      icon: Icons.notifications_off,
      title: 'Notifications Disabled',
      subtitle: 'Enable notifications to stay updated with important alerts about your properties and payments.',
      buttonText: 'Enable Notifications',
      onButtonPressed: () async {
        await notificationService.initialize();
        if (!notificationService.permissionGranted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please enable notifications in app settings'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      },
    );
  }

  Widget _buildEmptyView() {
    return const EmptyState(
      icon: Icons.notifications_none,
      title: 'No Notifications',
      subtitle: 'You\'re all caught up! New notifications will appear here when you receive them.',
    );
  }

  Widget _buildNotificationList(List<NotificationItem> notifications) {
    if (notifications.isEmpty) {
      return const EmptyState(
        icon: Icons.inbox,
        title: 'No Notifications',
        subtitle: 'No notifications in this category yet.',
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        // Refresh notifications if needed
        await Future.delayed(const Duration(seconds: 1));
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: notifications.length,
        itemBuilder: (context, index) {
          final notification = notifications[index];
          return _buildNotificationCard(notification);
        },
      ),
    );
  }

  Widget _buildNotificationCard(NotificationItem notification) {
    return Consumer<NotificationService>(
      builder: (context, notificationService, child) {
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () {
              if (!notification.isRead) {
                notificationService.markAsRead(notification.id);
              }
              _handleNotificationTap(notification);
            },
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: notification.isRead ? Colors.white : Colors.blue.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: notification.isRead
                      ? Colors.grey.withOpacity(0.3)
                      : Theme.of(context).primaryColor.withOpacity(0.3),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getNotificationTypeColor(notification.type).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      _getNotificationTypeIcon(notification.type),
                      color: _getNotificationTypeColor(notification.type),
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                notification.title,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: notification.isRead
                                      ? FontWeight.w500
                                      : FontWeight.bold,
                                  color: Colors.grey[800],
                                ),
                              ),
                            ),
                            if (!notification.isRead)
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: Theme.of(context).primaryColor,
                                  shape: BoxShape.circle,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          notification.body,
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              _formatTime(notification.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[500],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _getNotificationTypeColor(notification.type)
                                        .withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    _getNotificationTypeText(notification.type),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                      color: _getNotificationTypeColor(notification.type),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                InkWell(
                                  onTap: () {
                                    notificationService.clearNotification(notification.id);
                                  },
                                  child: Icon(
                                    Icons.close,
                                    size: 16,
                                    color: Colors.grey[500],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _showClearAllDialog(NotificationService notificationService) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Clear All Notifications'),
        content: const Text(
          'Are you sure you want to clear all notifications? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Clear All', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      notificationService.clearAllNotifications();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('All notifications cleared'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _handleNotificationTap(NotificationItem notification) {
    // Handle navigation based on notification payload
    if (notification.payload != null) {
      final parts = notification.payload!.split(':');
      if (parts.length >= 2) {
        final type = parts[0];
        final id = parts[1];

        switch (type) {
          case 'bill':
          // Navigate to bill detail
            print('Navigate to bill: $id');
            break;
          case 'revenue':
          // Navigate to revenue/dashboard
            Navigator.of(context).pop(); // Go back to dashboard
            break;
          default:
            print('Unknown notification type: $type');
        }
      }
    }
  }

  Color _getNotificationTypeColor(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return Colors.red;
      case NotificationType.reminder:
        return Colors.orange;
      case NotificationType.payment:
        return Colors.green;
      case NotificationType.revenue:
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  IconData _getNotificationTypeIcon(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return Icons.warning_rounded;
      case NotificationType.reminder:
        return Icons.schedule_rounded;
      case NotificationType.payment:
        return Icons.payment_rounded;
      case NotificationType.revenue:
        return Icons.trending_up_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _getNotificationTypeText(NotificationType type) {
    switch (type) {
      case NotificationType.overdue:
        return 'OVERDUE';
      case NotificationType.reminder:
        return 'REMINDER';
      case NotificationType.payment:
        return 'PAYMENT';
      case NotificationType.revenue:
        return 'REVENUE';
      default:
        return 'GENERAL';
    }
  }

  String _formatTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 7) {
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} days ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hours ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minutes ago';
    } else {
      return 'Just now';
    }
  }
}