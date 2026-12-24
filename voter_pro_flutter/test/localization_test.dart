import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:voter_pro_flutter/l10n/app_localizations.dart';
import 'package:voter_pro_flutter/utils/l10n_format.dart';

void main() {
  test('AppLocalizations supports en, hi, mr, ta', () {
    final codes = AppLocalizations.supportedLocales
        .map((l) => l.languageCode)
        .toList();
    expect(codes, ['en', 'hi', 'mr', 'ta']);
  });

  test('L10nFormat converts digits for Hindi, Marathi, and Tamil and normalizes back', () {
    expect(L10nFormat.digitsForLang('en', '0123456789'), '0123456789');
    expect(L10nFormat.digitsForLang('hi', '0123456789'), '०१२३४५६७८९');
    expect(L10nFormat.digitsForLang('mr', '0123456789'), '०१२३४५६७८९');
    expect(L10nFormat.digitsForLang('ta', '0123456789'), '௦௧௨௩௪௫௬௭௮௯');

    expect(L10nFormat.normalizeAsciiDigits('१२,४५८'), '12,458');
    expect(L10nFormat.normalizeAsciiDigits('௧௨,௪௫௮'), '12,458');
  });

  testWidgets('Gender, numbers, dates, and strings translate across en, hi, mr, ta', (
    tester,
  ) async {
    Future<void> pumpForLocale(Locale locale) async {
      late BuildContext capturedContext;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) {
              capturedContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(capturedContext)!;
      final formattedNum = L10nFormat.number(capturedContext, 12458);
      final formattedDate = L10nFormat.date(
        capturedContext,
        DateTime(2026, 12, 2),
      );
      final male = L10nFormat.gender(capturedContext, 'M');
      final female = L10nFormat.gender(capturedContext, 'F');
      final relFather = L10nFormat.relationType(capturedContext, 'FTHR');
      final relOptionalEmpty = L10nFormat.voterRelationOptional(capturedContext, {});
      final relShweta = L10nFormat.voterRelationOptional(capturedContext, {
        'relation_full_name': 'श्वेता पाटिल',
        'relation_full_name_l1': 'Shweta Patil',
      });
      expect(relOptionalEmpty, '');

      if (locale.languageCode == 'en') {
        expect(l10n.appName, 'Votors Pro');
        expect(formattedNum, '12,458');
        expect(formattedDate, '02/12/2026');
        expect(male, 'Male');
        expect(female, 'Female');
        expect(l10n.voter_relation, 'Relation');
        expect(relFather, 'Father');
        expect(relShweta, 'Shweta Patil');
      } else if (locale.languageCode == 'hi') {
        expect(l10n.appName, 'वोटर्स प्रो');
        expect(formattedNum, '१२,४५८');
        expect(formattedDate, '०२/१२/२०२६');
        expect(male, 'पुरुष');
        expect(female, 'महिला');
        expect(l10n.voter_relation, 'संबंधित नाम');
        expect(relFather, 'पिता');
        expect(relShweta, 'श्वेता पाटिल');
      } else if (locale.languageCode == 'mr') {
        expect(l10n.appName, 'वोटर्स प्रो');
        expect(formattedNum, '१२,४५८');
        expect(formattedDate, '०२/१२/२०२६');
        expect(male, 'पुरुष');
        expect(female, 'महिला');
        expect(l10n.voter_relation, 'नातेसंबंध');
        expect(relFather, 'वडील');
        expect(relShweta, 'श्वेता पाटिल');
      } else if (locale.languageCode == 'ta') {
        expect(l10n.appName, 'வோட்டர்ஸ் ப்ரோ');
        expect(formattedNum, '௧௨,௪௫௮');
        expect(formattedDate, '௦௨/௧௨/௨௦௨௬');
        expect(male, 'ஆண்');
        expect(female, 'பெண்');
        expect(l10n.voter_relation, 'உறவினர் பெயர்');
        expect(relFather, 'தந்தை');
        expect(relShweta, 'Shweta Patil');
      }
    }

    await pumpForLocale(const Locale('en'));
    await pumpForLocale(const Locale('hi'));
    await pumpForLocale(const Locale('mr'));
    await pumpForLocale(const Locale('ta'));
  });
}
