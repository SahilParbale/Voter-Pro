import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;

    final softwareList = [
      l10n.about_software1,
      l10n.about_software2,
      l10n.about_software3,
    ];

    final contactNumbers = ['8788114603', '7774035759', '7744907807'];

    return Scaffold(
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
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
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
  }
}
