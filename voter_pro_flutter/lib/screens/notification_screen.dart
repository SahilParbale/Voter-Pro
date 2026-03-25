import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';

class NotificationScreen extends StatelessWidget {
  const NotificationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    // Mock notifications data
    final notifications = [
      {
        'title': 'New Voter Added',
        'message': 'A new voter has been registered in Ward 12.',
        'time': DateTime.now().subtract(const Duration(minutes: 5)),
        'type': 'info',
        'isRead': false,
      },
      {
        'title': 'Survey Completed',
        'message': 'The booth-level survey for Booth 45 is now complete.',
        'time': DateTime.now().subtract(const Duration(hours: 2)),
        'type': 'success',
        'isRead': true,
      },
      {
        'title': 'System Update',
        'message': 'Application version 1.0.2 is now available for download.',
        'time': DateTime.now().subtract(const Duration(days: 1)),
        'type': 'warning',
        'isRead': true,
      },
      {
        'title': 'Meeting Reminder',
        'message': 'Party worker meeting scheduled for tomorrow at 10 AM.',
        'time': DateTime.now().subtract(const Duration(days: 2)),
        'type': 'event',
        'isRead': true,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          l10n.notification_title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        backgroundColor: AppTheme.primaryDark,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: l10n.notification_markAsRead,
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(l10n.notification_markAsReadSuccess)),
              );
            },
          ),
        ],
      ),
      body: notifications.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.notification_noNotifications,
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
          : ListView.separated(
              itemCount: notifications.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final notification = notifications[index];
                final isRead = notification['isRead'] as bool;
                final time = notification['time'] as DateTime;

                return Container(
                  color: isRead
                      ? Colors.transparent
                      : AppTheme.primaryColor.withOpacity(0.05),
                  child: ListTile(
                    leading: _buildNotificationIcon(
                      notification['type'] as String,
                    ),
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification['title'] as String,
                            style: GoogleFonts.inter(
                              fontWeight: isRead
                                  ? FontWeight.w500
                                  : FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        if (!isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          notification['message'] as String,
                          style: GoogleFonts.inter(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _formatTime(time, l10n),
                          style: GoogleFonts.inter(
                            color: Colors.grey[400],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    onTap: () {
                      // Handle notification tap
                    },
                  ),
                );
              },
            ),
    );
  }

  Widget _buildNotificationIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'success':
        icon = Icons.check_circle_outline;
        color = Colors.green;
        break;
      case 'warning':
        icon = Icons.warning_amber_rounded;
        color = Colors.orange;
        break;
      case 'event':
        icon = Icons.event_note;
        color = Colors.blue;
        break;
      case 'info':
      default:
        icon = Icons.info_outline;
        color = AppTheme.primaryColor;
    }

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }

  String _formatTime(DateTime dateTime, AppLocalizations l10n) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}${l10n.notification_ago_m}';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}${l10n.notification_ago_h}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}${l10n.notification_ago_d}';
    } else {
      return DateFormat('dd MMM yyyy').format(dateTime);
    }
  }
}
