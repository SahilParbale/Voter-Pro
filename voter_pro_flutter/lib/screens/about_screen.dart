import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:voter_pro_flutter/core/theme.dart';
import 'package:voter_pro_flutter/providers/language_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutScreen extends ConsumerWidget {
  const AboutScreen({super.key});

  Future<void> _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(
      scheme: 'tel',
      path: phoneNumber,
    );
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMarathi = ref.watch(languageProvider) == 'mr';

    final softwareList = isMarathi
        ? ['चाणक्य', 'ऑटो डायल', 'ऑनलाईन ऑफिस']
        : ['Chanakya', 'Auto Dial', 'Online Office'];

    final contactNumbers = ['8788114603', '7774035759', '7744907807'];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: Text(isMarathi ? 'आमच्याबद्दल' : 'About Us'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16).copyWith(bottom: 32),
        child: Column(
          children: [
            // Company Info Card
            Card(
              color: Colors.white,
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                            Icon(Icons.business_rounded, size: 80, color: AppTheme.primaryColor.withOpacity(0.5)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isMarathi ? 'कृष्णा कन्सल्टंट, पुणे' : 'Krishna Consultant, Pune',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      textAlign: TextAlign.center,
                    ),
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
                          ],
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isMarathi ? '३०+ वर्षांचा अनुभव' : '30+ Years Experience',
                          style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Main Description Card
            Card(
              color: Colors.white,
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.info_outline_rounded, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          isMarathi ? 'आमच्याबद्दल' : 'About Us',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isMarathi
                          ? 'गेल्या ३० वर्षांपासून खासदार, आमदार, नगरसेवक तसेच विविध राजकीय पदांवर काम करणाऱ्या लोकप्रतिनिधींना सल्ला आणि सेवा पुरवण्याचा आमचा समृद्ध अनुभव आहे.\n\nआजवर १५०० पेक्षा अधिक उमेदवारांना विजयाची दिशा दाखवण्याचे कार्य आम्ही यशस्वीरीत्या केले आहे.\n\nआमचे कार्यक्षेत्र सहा राज्यांपर्यंत विस्तारले असून, आधुनिक तंत्रज्ञानाचा वापर करून राजकीय मोहिमांसाठी प्रभावी उपाययोजना तयार करण्यामध्ये आम्ही अग्रस्थानी आहोत.'
                          : 'For the past 30 years, Krishna Consultant has been a trusted name offering strategic advice and professional services to Members of Parliament, MLAs, Corporators, and political leaders across India.\n\nWe have successfully guided over 1500 candidates in their election journeys.\n\nOur operations span across six states, delivering advanced and technology-driven solutions for modern political campaigns.',
                      style: TextStyle(color: Colors.grey[700], height: 1.5, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Software Solutions Card
            Card(
              color: Colors.white,
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.public_rounded, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          isMarathi ? 'आमची सॉफ्टवेअर्स' : 'Our Software Solutions',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isMarathi
                          ? 'देशातील राजकारण्यांसाठी पहिली तीन सॉफ्टवेअर्स तयार करण्याचा मान कृष्णा कन्सल्टंटला मिळाला आहे:'
                          : "Krishna Consultant proudly holds the distinction of creating India's first three software solutions designed exclusively for political leaders:",
                      style: TextStyle(color: Colors.grey[600], fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    Column(
                      children: softwareList
                          .map(
                            (software) => Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withOpacity(0.05),
                                border: Border.all(color: AppTheme.primaryColor.withOpacity(0.2)),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                software,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Services Card
            Card(
              color: Colors.white,
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                          isMarathi ? 'आमच्या सेवा' : 'Our Services',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isMarathi
                          ? 'निवडणुकीतील सर्व प्रकारच्या सेवा, डेटा व्यवस्थापन, रणनीती नियोजन, प्रचार प्रणालीकरण, बूथ व्यवस्थापनपासून ते डिजिटल मोहीमपर्यंत— सर्व सुविधा आम्ही एकाच छताखाली उपलब्ध करून देतो.'
                          : 'From data management, booth planning, election strategy, and ground-level campaign execution to digital outreach— we provide end-to-end election services under one roof.',
                      style: TextStyle(color: Colors.grey[700], height: 1.5, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Contact Card
            Card(
              color: Colors.white,
              elevation: 2,
              shadowColor: Colors.black.withOpacity(0.05),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.phone_rounded, color: AppTheme.primaryColor),
                        const SizedBox(width: 8),
                        Text(
                          isMarathi ? 'संपर्क' : 'Contact Us',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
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
                                  color: AppTheme.primaryColor.withOpacity(0.1),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(Icons.call_rounded, size: 16, color: AppTheme.primaryColor),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                number,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const Divider(height: 24),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.location_on_rounded, size: 16, color: AppTheme.primaryColor),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isMarathi ? 'कार्यालय' : 'Office',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              Text(
                                isMarathi ? 'पुणे, महाराष्ट्र' : 'Pune, Maharashtra',
                                style: TextStyle(color: Colors.grey[600], fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Footer
            Text(
              '© 2025 ${isMarathi ? 'कृष्णा कन्सल्टंट' : 'Krishna Consultant'}. ${isMarathi ? 'सर्व हक्क राखीव.' : 'All rights reserved.'}',
              style: TextStyle(color: Colors.grey[500], fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
