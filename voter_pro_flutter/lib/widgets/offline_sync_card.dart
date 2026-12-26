import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/providers/offline_sync_provider.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

/// Executive Offline SQLite download & delta-sync card shown on Dashboard
/// and in Settings -> Data & Sync. Hidden automatically on Web targets.
class OfflineSyncCard extends ConsumerWidget {
  final bool compactMode;

  const OfflineSyncCard({super.key, this.compactMode = false});

  String _formatMb(BuildContext context, int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
    return '${L10nFormat.digits(context, mb)} MB';
  }

  String _formatSyncTime(BuildContext context, DateTime? dt) {
    if (dt == null) return '-';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${L10nFormat.date(context, local)} $hh:$mm';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(offlineSyncProvider);
    final l10n = AppLocalizations.of(context)!;
    if (!state.isSupported) return const SizedBox.shrink();

    if (compactMode) {
      if (!state.isReady && !state.isDownloading && state.bannerDismissed) {
        return const SizedBox.shrink();
      }
      if (state.isReady && !state.isDownloading) {
        return AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          borderColor: AppTheme.successColor.withValues(alpha: 0.3),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: AppTheme.successColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.offline_pin_rounded,
                  color: AppTheme.successColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.offline_ready(
                        L10nFormat.number(context, state.downloadedCount),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                    ),
                    if (state.pendingMutations > 0)
                      Text(
                        l10n.offline_pendingEdits(
                          L10nFormat.number(context, state.pendingMutations),
                        ),
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppTheme.warningDark,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
              ),
              if (state.isSyncing)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppTheme.primaryColor,
                  ),
                )
              else
                AppStatusPill(
                  label: state.lastSyncAt != null
                      ? _formatSyncTime(context, state.lastSyncAt)
                      : 'Auto-Sync',
                  color: AppTheme.successColor,
                  icon: Icons.cloud_done_outlined,
                ),
            ],
          ),
        );
      }

      return AppCard(
        padding: const EdgeInsets.all(14),
        borderColor: AppTheme.brand200,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.brand50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.cloud_download_rounded,
                    color: AppTheme.primaryDark,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.offline_title,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        state.isDownloading
                            ? l10n.offline_downloading(
                                L10nFormat.number(context, state.downloadedCount),
                                L10nFormat.number(
                                  context,
                                  state.totalCount > 0
                                      ? state.totalCount
                                      : state.downloadedCount,
                                ),
                              )
                            : l10n.offline_downloadDesc,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (!state.isDownloading)
                  IconButton(
                    icon: const Icon(Icons.close_rounded, size: 18, color: AppTheme.inkMuted),
                    visualDensity: VisualDensity.compact,
                    onPressed: () =>
                        ref.read(offlineSyncProvider.notifier).dismissBanner(),
                  ),
              ],
            ),
            if (state.isDownloading) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: state.totalCount > 0 ? state.progress : null,
                  minHeight: 7,
                  backgroundColor: AppTheme.brand50,
                  valueColor:
                      const AlwaysStoppedAnimation<Color>(AppTheme.primaryDark),
                ),
              ),
            ] else ...[
              if (state.error != null) ...[
                const SizedBox(height: 8),
                Text(
                  state.error!,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppTheme.errorColor,
                  ),
                ),
              ],
              const SizedBox(height: 10),
              SizedBox(
                height: 40,
                child: ElevatedButton.icon(
                  onPressed: () => ref
                      .read(offlineSyncProvider.notifier)
                      .downloadFullDatabase(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    l10n.offline_downloadBtn,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    // Full management card for Settings -> Data tab
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: state.isReady
                      ? AppTheme.successColor.withValues(alpha: 0.12)
                      : AppTheme.brand50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  state.isReady
                      ? Icons.offline_pin_rounded
                      : Icons.storage_rounded,
                  color: state.isReady
                      ? AppTheme.successColor
                      : AppTheme.primaryDark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.offline_title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
              ),
              AppStatusPill(
                label: state.isReady
                    ? l10n.offline_ready(
                        L10nFormat.number(context, state.downloadedCount),
                      )
                    : 'Server Mode',
                color: state.isReady
                    ? AppTheme.successColor
                    : AppTheme.primaryDark,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.offline_downloadDesc,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: AppTheme.inkSecondary,
              height: 1.4,
            ),
          ),
          if (state.isDownloading) ...[
            const SizedBox(height: 12),
            Text(
              l10n.offline_downloading(
                L10nFormat.number(context, state.downloadedCount),
                L10nFormat.number(
                  context,
                  state.totalCount > 0 ? state.totalCount : state.downloadedCount,
                ),
              ),
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.primaryDark,
              ),
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: state.totalCount > 0 ? state.progress : null,
                minHeight: 8,
                backgroundColor: AppTheme.brand50,
                valueColor:
                    const AlwaysStoppedAnimation<Color>(AppTheme.primaryDark),
              ),
            ),
          ],
          if (state.isReady) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                AppStatusPill(
                  label: _formatMb(context, state.dbSizeBytes),
                  color: AppTheme.inkSecondary,
                  icon: Icons.sd_storage_outlined,
                ),
                AppStatusPill(
                  label: 'Sync: ${_formatSyncTime(context, state.lastSyncAt)}',
                  color: AppTheme.primaryColor,
                  icon: Icons.schedule_rounded,
                ),
                if (state.pendingMutations > 0)
                  AppStatusPill(
                    label: l10n.offline_pendingEdits(
                      L10nFormat.number(context, state.pendingMutations),
                    ),
                    color: AppTheme.warningDark,
                    icon: Icons.cloud_upload_outlined,
                  ),
              ],
            ),
          ],
          if (state.error != null) ...[
            const SizedBox(height: 10),
            Text(
              state.error!,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: AppTheme.errorColor,
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: state.isDownloading
                  ? null
                  : () => ref
                      .read(offlineSyncProvider.notifier)
                      .downloadFullDatabase(),
              icon: const Icon(Icons.cloud_download_rounded, size: 19),
              label: Text(
                state.isReady
                    ? l10n.offline_redownloadBtn
                    : l10n.offline_downloadBtn,
              ),
            ),
          ),
          if (state.isReady) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: OutlinedButton.icon(
                onPressed: (state.isDownloading || state.isSyncing)
                    ? null
                    : () => ref
                        .read(offlineSyncProvider.notifier)
                        .deleteOfflineData(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.errorColor,
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(l10n.offline_deleteBtn),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

