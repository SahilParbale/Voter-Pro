import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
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
  final List<Map<String, dynamic>> _notifications = [
    {
      'id': 1,
      'time': DateTime.now().subtract(const Duration(minutes: 5)),
      'type': 'info',
      'isRead': false,
    },
    {
      'id': 2,
      'time': DateTime.now().subtract(const Duration(hours: 2)),
      'type': 'success',
      'isRead': true,
    },
    {
      'id': 3,
      'time': DateTime.now().subtract(const Duration(days: 1)),
      'type': 'warning',
      'isRead': true,
    },
    {
      'id': 4,
      'time': DateTime.now().subtract(const Duration(days: 2)),
      'type': 'event',
      'isRead': true,
    },
  ];

  String _titleFor(int id, AppLocalizations l10n) {
    switch (id) {
      case 1:
        return l10n.notification_item1Title;
      case 2:
        return l10n.notification_item2Title;
      case 3:
        return l10n.notification_item3Title;
      default:
        return l10n.notification_item4Title;
    }
  }

  String _messageFor(BuildContext context, int id, AppLocalizations l10n) {
    switch (id) {
      case 1:
        return l10n.notification_item1Msg(L10nFormat.digits(context, '12'));
      case 2:
        return l10n.notification_item2Msg(L10nFormat.digits(context, '45'));
      case 3:
        return l10n.notification_item3Msg(L10nFormat.digits(context, '1.0.2'));
      default:
        return l10n.notification_item4Msg(
          L10nFormat.digits(context, l10n.notification_time10Am),
        );
    }
  }

  void _markAllRead(AppLocalizations l10n) {
    setState(() {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.notification_markAsReadSuccess)),
    );
  }

  Widget _buildList(AppLocalizations l10n, {bool isDesktop = false}) {
    if (_notifications.isEmpty) {
      return AppEmptyState(
        icon: Icons.notifications_off_outlined,
        title: l10n.notification_noNotifications,
      );
    }

    return ListView.separated(
      padding: EdgeInsets.all(isDesktop ? 0 : AppTheme.pagePadding),
      itemCount: _notifications.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final notification = _notifications[index];
        final id = notification['id'] as int;
        final isRead = notification['isRead'] as bool;
        final time = notification['time'] as DateTime;
        final type = notification['type'] as String;

        return AppCard(
          borderColor: isRead ? AppTheme.lightBorder : AppTheme.brand200,
          backgroundColor: isRead ? Colors.white : AppTheme.brand50.withValues(alpha: 0.6),
          padding: const EdgeInsets.all(14),
          onTap: () => setState(() => notification['isRead'] = true),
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
                            _titleFor(id, l10n),
                            style: GoogleFonts.inter(
                              fontWeight: isRead ? FontWeight.w400 : FontWeight.w600,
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
                      _messageFor(context, id, l10n),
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final unreadCount = _notifications.where((n) => n['isRead'] == false).length;
    final r = DesktopResponsive.of(context);

    if (r.isDesktop) {
      return Padding(
        padding: r.screenPadding,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: r.formMaxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      AppStatusPill(
                        label: unreadCount > 0
                            ? l10n.notification_unreadAlerts(
                                L10nFormat.number(context, unreadCount),
                              )
                            : l10n.notification_allCaughtUp,
                        color: unreadCount > 0 ? AppTheme.primaryDark : AppTheme.successColor,
                        showDot: unreadCount > 0,
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _markAllRead(l10n),
                        icon: const Icon(Icons.done_all_rounded, size: 17),
                        label: Text(l10n.notification_markAsRead),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildList(l10n, isDesktop: true)),
              ],
            ),
          ),
        ),
      );
    }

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
                onTap: () => _markAllRead(l10n),
              ),
            ],
          ),
          Expanded(child: _buildList(l10n)),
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

  String _formatTime(BuildContext context, DateTime dateTime, AppLocalizations l10n) {
    final difference = DateTime.now().difference(dateTime);

    if (difference.inMinutes < 60) {
      return '${L10nFormat.number(context, difference.inMinutes)}${l10n.notification_ago_m}';
    } else if (difference.inHours < 24) {
      return '${L10nFormat.number(context, difference.inHours)}${l10n.notification_ago_h}';
    } else if (difference.inDays < 7) {
      return '${L10nFormat.number(context, difference.inDays)}${l10n.notification_ago_d}';
    } else {
      return L10nFormat.date(context, dateTime);
    }
  }
}
