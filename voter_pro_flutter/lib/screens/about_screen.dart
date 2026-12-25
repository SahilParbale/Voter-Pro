import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher/url_launcher.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/core/desktop_responsive.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _launchUriOrCopy(
    BuildContext context,
    AppLocalizations l10n,
    Uri uri,
    String copyValue,
  ) async {
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (context.mounted) {
      await Clipboard.setData(ClipboardData(text: copyValue));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.about_phoneCopied(copyValue)),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final r = DesktopResponsive.of(context);

    final softwareList = [
      l10n.about_software1,
      l10n.about_software2,
      l10n.about_software3,
      l10n.about_software4,
    ];

    const contactNumbers = ['8788114603', '7058731515'];
    const contactEmail = 'info@codecraft.net.in';
    const websiteDisplay = 'www.codecraft.net.in';
    const websiteUrl = 'https://www.codecraft.net.in';
    const mapsUrl = 'https://maps.google.com/?q=Prabhat+Road+Pune+411004';
    final yearsStr = L10nFormat.digits(context, '15');
    final candidatesStr = L10nFormat.digits(context, '1500');
    final yearStr = L10nFormat.digits(context, '2026');

    final content = SingleChildScrollView(
      padding: EdgeInsets.all(r.isDesktop ? r.contentPadding : AppTheme.pagePadding)
          .copyWith(bottom: 32),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: r.isDesktop ? 980 : double.infinity),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: AppTheme.lightBorder,
                          width: 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(21),
                        child: Image.asset(
                          'assets/images/codecraft_logo.jpg',
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.business_rounded,
                            size: 42,
                            color: AppTheme.primaryDark,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l10n.about_companyName,
                      style: GoogleFonts.inter(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.inkPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    AppStatusPill(
                      label: l10n.about_experienceBadge(yearsStr),
                      color: AppTheme.warningDark,
                      icon: Icons.star_rounded,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      Icons.info_outline_rounded,
                      l10n.about_overview,
                    ),
                    const Divider(height: 22),
                    Text(
                      l10n.about_description(yearsStr, candidatesStr),
                      style: GoogleFonts.inter(
                        color: AppTheme.inkSecondary,
                        height: 1.55,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      Icons.apps_rounded,
                      l10n.about_softwareTitle,
                    ),
                    const Divider(height: 22),
                    Text(
                      l10n.about_softwareIntro,
                      style: GoogleFonts.inter(
                        color: AppTheme.inkMuted,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...softwareList.map(
                      (software) => Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppTheme.brand50,
                          border: Border.all(color: AppTheme.brand200),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: AppTheme.primaryDark,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                software,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.primaryDark,
                                  fontSize: 14.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      Icons.verified_outlined,
                      l10n.about_servicesTitle,
                    ),
                    const Divider(height: 22),
                    Text(
                      l10n.about_servicesDesc,
                      style: GoogleFonts.inter(
                        color: AppTheme.inkSecondary,
                        height: 1.55,
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _sectionTitle(
                      Icons.phone_in_talk_rounded,
                      l10n.about_contactUs,
                    ),
                    const Divider(height: 22),
                    ...contactNumbers.map(
                      (number) => _buildContactTile(
                        onTap: () => _launchUriOrCopy(
                          context,
                          l10n,
                          Uri(scheme: 'tel', path: '+91$number'),
                          L10nFormat.digits(context, number),
                        ),
                        icon: Icons.call_rounded,
                        iconColor: AppTheme.successColor,
                        iconBg: AppTheme.successColor.withValues(alpha: 0.12),
                        label: L10nFormat.digits(context, number),
                        tabularFigures: true,
                      ),
                    ),
                    _buildContactTile(
                      onTap: () => _launchUriOrCopy(
                        context,
                        l10n,
                        Uri(scheme: 'mailto', path: contactEmail),
                        contactEmail,
                      ),
                      icon: Icons.email_rounded,
                      iconColor: AppTheme.primaryDark,
                      iconBg: AppTheme.brand50,
                      label: contactEmail,
                    ),
                    _buildContactTile(
                      onTap: () => _launchUriOrCopy(
                        context,
                        l10n,
                        Uri.parse(websiteUrl),
                        websiteUrl,
                      ),
                      icon: Icons.language_rounded,
                      iconColor: AppTheme.primaryDark,
                      iconBg: AppTheme.brand50,
                      label: websiteDisplay,
                    ),
                    const Divider(height: 16),
                    InkWell(
                      onTap: () => _launchUriOrCopy(
                        context,
                        l10n,
                        Uri.parse(mapsUrl),
                        l10n.about_officeAddress,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(9),
                              decoration: const BoxDecoration(
                                color: AppTheme.brand50,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.location_on_rounded,
                                size: 18,
                                color: AppTheme.primaryDark,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.about_office,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w500,
                                      fontSize: 14,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  Text(
                                    l10n.about_officeAddress,
                                    style: GoogleFonts.inter(
                                      color: AppTheme.inkMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Icon(
                              Icons.arrow_outward_rounded,
                              size: 16,
                              color: AppTheme.inkMuted,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                l10n.about_copyright(yearStr),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(color: AppTheme.inkMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );

    if (r.isDesktop) return content;

    return Scaffold(
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: l10n.dashboard_about,
            subtitle:
                '${l10n.appName} v${L10nFormat.digits(context, kAppVersion)} • ${l10n.about_brandShort}',
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  Widget _buildContactTile({
    required VoidCallback onTap,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    bool tabularFigures = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.lightBorder),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: iconColor),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.inkPrimary,
                    fontFeatures: tabularFigures
                        ? const [FontFeature.tabularFigures()]
                        : null,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_outward_rounded,
                size: 16,
                color: AppTheme.inkMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppTheme.brand50,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: AppTheme.primaryDark, size: 18),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.inkPrimary,
          ),
        ),
      ],
    );
  }
}
