import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  final List<bool> _readStates = [false, true, true, true];
  final List<DateTime> _timestamps = [
    DateTime.now().subtract(const Duration(minutes: 5)),
    DateTime.now().subtract(const Duration(hours: 2)),
    DateTime.now().subtract(const Duration(days: 1)),
    DateTime.now().subtract(const Duration(days: 2)),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final notifications = [
      {
        'title': l10n.notification_item1Title,
        'message': l10n.notification_item1Msg(L10nFormat.digits(context, '12')),
        'time': _timestamps[0],
        'type': 'info',
        'isRead': _readStates[0],
      },
      {
        'title': l10n.notification_item2Title,
        'message': l10n.notification_item2Msg(L10nFormat.digits(context, '45')),
        'time': _timestamps[1],
        'type': 'success',
        'isRead': _readStates[1],
      },
      {
        'title': l10n.notification_item3Title,
        'message': l10n.notification_item3Msg(L10nFormat.digits(context, '1.0.2')),
        'time': _timestamps[2],
        'type': 'warning',
        'isRead': _readStates[2],
      },
      {
        'title': l10n.notification_item4Title,
        'message': l10n.notification_item4Msg(l10n.notification_time10Am),
        'time': _timestamps[3],
        'type': 'event',
        'isRead': _readStates[3],
      },
    ];

    final unreadCount = _readStates.where((r) => !r).length;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.notification_title,
            subtitle: unreadCount > 0
                ? l10n.notification_unreadAlerts(
                    L10nFormat.number(context, unreadCount),
                  )
                : l10n.notification_allCaughtUp,
            actions: [
              AppHeaderActionButton(
                icon: Icons.done_all_rounded,
                tooltip: l10n.notification_markAsRead,
                onTap: () {
                  setState(() {
                    for (int i = 0; i < _readStates.length; i++) {
                      _readStates[i] = true;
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
            child: notifications.isEmpty
                ? AppEmptyState(
                    icon: Icons.notifications_off_outlined,
                    title: l10n.notification_noNotifications,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppTheme.pagePadding),
                    itemCount: notifications.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final notification = notifications[index];
                      final isRead = notification['isRead'] as bool;
                      final time = notification['time'] as DateTime;
                      final type = notification['type'] as String;

                      return AppCard(
                        borderColor: isRead ? AppTheme.lightBorder : AppTheme.brand200,
                        backgroundColor:
                            isRead ? Colors.white : AppTheme.brand50.withValues(alpha: 0.6),
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          setState(() => _readStates[index] = true);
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
                                    _formatTime(context, time, l10n),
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

  String _formatTime(
    BuildContext context,
    DateTime dateTime,
    AppLocalizations l10n,
  ) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inMinutes < 60) {
      final mins = L10nFormat.digits(context, '${difference.inMinutes}');
      return '$mins${l10n.notification_ago_m}';
    } else if (difference.inHours < 24) {
      final hrs = L10nFormat.digits(context, '${difference.inHours}');
      return '$hrs${l10n.notification_ago_h}';
    } else if (difference.inDays < 7) {
      final days = L10nFormat.digits(context, '${difference.inDays}');
      return '$days${l10n.notification_ago_d}';
    } else {
      final langCode = Localizations.localeOf(context).languageCode;
      return L10nFormat.digits(
        context,
        DateFormat('dd MMM yyyy', langCode).format(dateTime),
      );
    }
  }
}
