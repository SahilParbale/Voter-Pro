import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final List<Map<String, dynamic>> _notifications = [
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final unreadCount = _notifications.where((n) => n['isRead'] == false).length;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.notification_title,
            subtitle: unreadCount > 0 ? '$unreadCount unread alerts' : 'All caught up',
            actions: [
              AppHeaderActionButton(
                icon: Icons.done_all_rounded,
                tooltip: l10n.notification_markAsRead,
                onTap: () {
                  setState(() {
                    for (final n in _notifications) {
                      n['isRead'] = true;
                    }
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(l10n.notification_markAsReadSuccess)),
                  );
                },
              ),
            ],
          ),
          Expanded(
            child: _notifications.isEmpty
                ? AppEmptyState(
                    icon: Icons.notifications_off_outlined,
                    title: l10n.notification_noNotifications,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppTheme.pagePadding),
                    itemCount: _notifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final notification = _notifications[index];
                      final isRead = notification['isRead'] as bool;
                      final time = notification['time'] as DateTime;
                      final type = notification['type'] as String;

                      return AppCard(
                        borderColor: isRead ? AppTheme.lightBorder : AppTheme.brand200,
                        backgroundColor: isRead ? Colors.white : AppTheme.brand50.withValues(alpha: 0.6),
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          setState(() => notification['isRead'] = true);
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildNotificationIcon(type),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          notification['title'] as String,
                                          style: GoogleFonts.inter(
                                            fontWeight: isRead ? FontWeight.w600 : FontWeight.w700,
                                            fontSize: 15,
                                            color: AppTheme.inkPrimary,
                                          ),
                                        ),
                                      ),
                                      if (!isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: const BoxDecoration(
                                            color: AppTheme.primaryColor,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    notification['message'] as String,
                                    style: GoogleFonts.inter(
                                      color: AppTheme.inkSecondary,
                                      fontSize: 13.5,
                                      height: 1.4,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _formatTime(time, l10n),
                                    style: GoogleFonts.inter(
                                      color: AppTheme.inkMuted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationIcon(String type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'success':
        icon = Icons.check_circle_outline_rounded;
        color = AppTheme.successColor;
        break;
      case 'warning':
        icon = Icons.warning_amber_rounded;
        color = AppTheme.warningDark;
        break;
      case 'event':
        icon = Icons.event_note_rounded;
        color = AppTheme.primaryColor;
        break;
      case 'info':
      default:
        icon = Icons.info_outline_rounded;
        color = AppTheme.primaryDark;
    }

    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, color: color, size: 22),
    );
  }

  String _formatTime(DateTime dateTime, AppLocalizations l10n) {
    final difference = DateTime.now().difference(dateTime);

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
