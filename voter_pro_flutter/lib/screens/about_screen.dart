import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
// ignore: depend_on_referenced_packages
import 'package:url_launcher/url_launcher.dart';
import 'package:voter_pro_flutter/core/constants.dart';
import 'package:voter_pro_flutter/core/theme.dart';
<<<<<<< HEAD
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:url_launcher/url_launcher.dart';
=======
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:voter_pro_flutter/widgets/app_ui.dart';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _makePhoneCall(BuildContext context, String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else if (context.mounted) {
      await Clipboard.setData(ClipboardData(text: phoneNumber));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Phone number copied: $phoneNumber')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
<<<<<<< HEAD
    final l10n = AppLocalizations.of(context)!;
=======
    final isMarathi = ref.watch(languageProvider).languageCode == 'mr';
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222

    final softwareList = [
      l10n.about_software1,
      l10n.about_software2,
      l10n.about_software3,
    ];

    const contactNumbers = ['8788114603', '7774035759', '7744907807'];

    return Scaffold(
<<<<<<< HEAD
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(l10n.dashboard_about),
        backgroundColor: AppTheme.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16).copyWith(bottom: 32),
        child: Column(
          children: [
            // Company Info Card
            Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    SizedBox(
                      height: 120,
                      width: 120,
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) =>
                            Icon(Icons.business_rounded, size: 80, color: AppTheme.primaryDark.withValues(alpha: 0.5)))),
                    const SizedBox(height: 16),
                    Text(
                      l10n.about_companyName,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                            Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                            Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                            Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                            Icon(Icons.star_rounded, color: Colors.amber, size: 18),
                          ]),
                        const SizedBox(width: 8),
                        Text(
                          l10n.about_experienceBadge(L10nFormat.digits(context, '30')),
                          style: TextStyle(fontSize: 13, color: Colors.grey[600])),
                      ]),
                  ]))),
            const SizedBox(height: 16),

            // Main Description Card
            Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline_rounded, color: AppTheme.primaryDark),
                        const SizedBox(width: 8),
                        Text(
                          l10n.dashboard_about,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ]),
                    const SizedBox(height: 16),
                    Text(
                      l10n.about_description(
                        L10nFormat.digits(context, '30'),
                        L10nFormat.digits(context, '1500'),
                      ),
                      style: TextStyle(color: Colors.grey[700], height: 1.5, fontSize: 14)),
                  ]))),
            const SizedBox(height: 16),

            // Software Solutions Card
            Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.public_rounded, color: AppTheme.primaryDark),
                        const SizedBox(width: 8),
                        Text(
                          l10n.about_softwareTitle,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ]),
                    const SizedBox(height: 12),
                    Text(
                      l10n.about_softwareIntro,
                      style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                    const SizedBox(height: 16),
                    Column(
                      children: softwareList
                          .map(
                            (software) => Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(alpha: 0.05),
                                border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.2)),
                                borderRadius: BorderRadius.circular(8)),
                              child: Text(
                                software,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryDark,
                                  fontSize: 15))))
                          .toList()),
                  ]))),
            const SizedBox(height: 16),

            // Services Card
            Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.favorite_rounded, color: Colors.red),
                        const SizedBox(width: 8),
                        Text(
                          l10n.about_servicesTitle,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ]),
                    const SizedBox(height: 16),
                    Text(
                      l10n.about_servicesDesc,
                      style: TextStyle(color: Colors.grey[700], height: 1.5, fontSize: 14)),
                  ]))),
            const SizedBox(height: 16),

            // Contact Card
            Card(
              elevation: 2,
              shadowColor: Colors.black.withValues(alpha: 0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.phone_rounded, color: AppTheme.primaryDark),
                        const SizedBox(width: 8),
                        Text(
                          l10n.about_contactUs,
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ]),
                    const SizedBox(height: 16),
                    ...contactNumbers.map(
                      (number) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => _makePhoneCall(number),
                          borderRadius: BorderRadius.circular(8),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                  shape: BoxShape.circle),
                                child: const Icon(Icons.call_rounded, size: 16, color: AppTheme.primaryDark)),
                              const SizedBox(width: 12),
                              Text(
                                L10nFormat.digits(context, number),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600)),
                            ])))),
                    const Divider(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
=======
      backgroundColor: AppTheme.lightBg,
      body: Column(
        children: [
          AppCurvedHeader(
            showBack: true,
            title: isMarathi ? 'आमच्याबद्दल' : 'About Us',
            subtitle: '$kAppName v$kAppVersion • Krishna Consultant',
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppTheme.pagePadding,
                16,
                AppTheme.pagePadding,
                32,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Organization Hero Card
                  AppCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
                      children: [
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
<<<<<<< HEAD
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle),
                          child: const Icon(Icons.location_on_rounded, size: 16, color: AppTheme.primaryDark)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.about_office,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              Text(
                                l10n.about_officeAddress,
                                style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                            ])),
                      ]),
                  ]))),
            const SizedBox(height: 24),

            // Footer
            Text(
              l10n.about_copyright(L10nFormat.digits(context, '2025')),
              style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          ])));
=======
                            color: AppTheme.brand50,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppTheme.brand200, width: 1.5),
                          ),
                          child: ClipOval(
                            child: Image.asset(
                              'assets/images/logo.png',
                              fit: BoxFit.contain,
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
                          isMarathi ? 'कृष्णा कन्सल्टंट, पुणे' : 'Krishna Consultant, Pune',
                          style: GoogleFonts.inter(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.inkPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 10),
                        AppStatusPill(
                          label: isMarathi ? '३०+ वर्षांचा अनुभव' : '30+ Years Experience',
                          color: AppTheme.warningDark,
                          icon: Icons.star_rounded,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Overview Card
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          Icons.info_outline_rounded,
                          isMarathi ? 'आमच्याबद्दल' : 'Overview',
                        ),
                        const Divider(height: 22),
                        Text(
                          isMarathi
                              ? 'गेल्या ३० वर्षांपासून खासदार, आमदार, नगरसेवक तसेच विविध राजकीय पदांवर काम करणाऱ्या लोकप्रतिनिधींना सल्ला आणि सेवा पुरवण्याचा आमचा समृद्ध अनुभव आहे.\n\nआजवर १५०० पेक्षा अधिक उमेदवारांना विजयाची दिशा दाखवण्याचे कार्य आम्ही यशस्वीरीत्या केले आहे.\n\nआमचे कार्यक्षेत्र सहा राज्यांपर्यंत विस्तारले असून, आधुनिक तंत्रज्ञानाचा वापर करून राजकीय मोहिमांसाठी प्रभावी उपाययोजना तयार करण्यामध्ये आम्ही अग्रस्थानी आहोत.'
                              : 'For the past 30 years, Krishna Consultant has been a trusted name offering strategic advice and professional services to Members of Parliament, MLAs, Corporators, and political leaders across India.\n\nWe have successfully guided over 1500 candidates in their election journeys.\n\nOur operations span across six states, delivering advanced and technology-driven solutions for modern political campaigns.',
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

                  // Software Solutions Card
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          Icons.apps_rounded,
                          isMarathi ? 'आमची सॉफ्टवेअर्स' : 'Our Software Solutions',
                        ),
                        const Divider(height: 22),
                        Text(
                          isMarathi
                              ? 'देशातील राजकारण्यांसाठी पहिली तीन सॉफ्टवेअर्स तयार करण्याचा मान कृष्णा कन्सल्टंटला मिळाला आहे:'
                              : "Krishna Consultant proudly holds the distinction of creating India's first three software solutions designed exclusively for political leaders:",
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
                                Text(
                                  software,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryDark,
                                    fontSize: 14.5,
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

                  // Services Card
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          Icons.verified_outlined,
                          isMarathi ? 'आमच्या सेवा' : 'Our Services',
                        ),
                        const Divider(height: 22),
                        Text(
                          isMarathi
                              ? 'निवडणुकीतील सर्व प्रकारच्या सेवा, डेटा व्यवस्थापन, रणनीती नियोजन, प्रचार प्रणालीकरण, बूथ व्यवस्थापनपासून ते डिजिटल मोहीमपर्यंत— सर्व सुविधा आम्ही एकाच छताखाली उपलब्ध करून देतो.'
                              : 'From data management, booth planning, election strategy, and ground-level campaign execution to digital outreach— we provide end-to-end election services under one roof.',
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

                  // Contact Card
                  AppCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          Icons.phone_in_talk_rounded,
                          isMarathi ? 'संपर्क' : 'Contact Us',
                        ),
                        const Divider(height: 22),
                        ...contactNumbers.map(
                          (number) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => _makePhoneCall(context, number),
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
                                        color: AppTheme.successColor.withValues(alpha: 0.12),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.call_rounded,
                                        size: 16,
                                        color: AppTheme.successColor,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        number,
                                        style: GoogleFonts.inter(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.inkPrimary,
                                          fontFeatures: const [FontFeature.tabularFigures()],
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
                          ),
                        ),
                        const Divider(height: 22),
                        Row(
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
                                    isMarathi ? 'कार्यालय' : 'Office',
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: AppTheme.inkPrimary,
                                    ),
                                  ),
                                  Text(
                                    isMarathi ? 'पुणे, महाराष्ट्र' : 'Pune, Maharashtra',
                                    style: GoogleFonts.inter(
                                      color: AppTheme.inkMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  Text(
                    '© 2026 ${isMarathi ? 'कृष्णा कन्सल्टंट' : 'Krishna Consultant'}. ${isMarathi ? 'सर्व हक्क राखीव.' : 'All rights reserved.'}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: AppTheme.inkMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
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
            fontWeight: FontWeight.w700,
            color: AppTheme.inkPrimary,
          ),
        ),
      ],
    );
>>>>>>> 7d9a064186e94a6c61a5e16545a32014311ba222
  }
}
