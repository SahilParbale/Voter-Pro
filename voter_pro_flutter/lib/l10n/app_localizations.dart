import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_hi.dart';
import 'app_localizations_mr.dart';
import 'app_localizations_ta.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('hi'),
    Locale('mr'),
    Locale('ta'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Voter Pro'**
  String get appName;

  /// No description provided for @login_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get login_welcome;

  /// No description provided for @login_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue to Voter Pro'**
  String get login_subtitle;

  /// No description provided for @login_fullName.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get login_fullName;

  /// No description provided for @login_fullNamePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name'**
  String get login_fullNamePlaceholder;

  /// No description provided for @login_mobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number'**
  String get login_mobile;

  /// No description provided for @login_mobilePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter mobile number'**
  String get login_mobilePlaceholder;

  /// No description provided for @login_email.
  ///
  /// In en, this message translates to:
  /// **'Email (optional)'**
  String get login_email;

  /// No description provided for @login_emailPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter email address'**
  String get login_emailPlaceholder;

  /// No description provided for @login_activationKey.
  ///
  /// In en, this message translates to:
  /// **'Activation Key'**
  String get login_activationKey;

  /// No description provided for @login_activationKeyPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Enter activation key'**
  String get login_activationKeyPlaceholder;

  /// No description provided for @login_submit.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get login_submit;

  /// No description provided for @login_loading.
  ///
  /// In en, this message translates to:
  /// **'Signing in...'**
  String get login_loading;

  /// No description provided for @login_error.
  ///
  /// In en, this message translates to:
  /// **'Login Failed'**
  String get login_error;

  /// No description provided for @login_invalidKey.
  ///
  /// In en, this message translates to:
  /// **'Invalid Activation Key'**
  String get login_invalidKey;

  /// No description provided for @dashboard_title.
  ///
  /// In en, this message translates to:
  /// **'Dashboard'**
  String get dashboard_title;

  /// No description provided for @dashboard_search.
  ///
  /// In en, this message translates to:
  /// **'Search Voters'**
  String get dashboard_search;

  /// No description provided for @dashboard_reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get dashboard_reports;

  /// No description provided for @dashboard_statistics.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get dashboard_statistics;

  /// No description provided for @dashboard_users.
  ///
  /// In en, this message translates to:
  /// **'User Management'**
  String get dashboard_users;

  /// No description provided for @dashboard_settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get dashboard_settings;

  /// No description provided for @dashboard_survey.
  ///
  /// In en, this message translates to:
  /// **'Survey'**
  String get dashboard_survey;

  /// No description provided for @dashboard_map.
  ///
  /// In en, this message translates to:
  /// **'Ward Map'**
  String get dashboard_map;

  /// No description provided for @dashboard_about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get dashboard_about;

  /// No description provided for @dashboard_query.
  ///
  /// In en, this message translates to:
  /// **'Query'**
  String get dashboard_query;

  /// No description provided for @dashboard_logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get dashboard_logout;

  /// No description provided for @search_title.
  ///
  /// In en, this message translates to:
  /// **'Search Voters'**
  String get search_title;

  /// No description provided for @search_placeholder.
  ///
  /// In en, this message translates to:
  /// **'Search by name, voter ID...'**
  String get search_placeholder;

  /// No description provided for @search_noResults.
  ///
  /// In en, this message translates to:
  /// **'No voters found'**
  String get search_noResults;

  /// No description provided for @search_loading.
  ///
  /// In en, this message translates to:
  /// **'Searching...'**
  String get search_loading;

  /// No description provided for @reports_title.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports_title;

  /// No description provided for @reports_addressWise.
  ///
  /// In en, this message translates to:
  /// **'Address Wise'**
  String get reports_addressWise;

  /// No description provided for @reports_casteWise.
  ///
  /// In en, this message translates to:
  /// **'Caste Wise'**
  String get reports_casteWise;

  /// No description provided for @reports_familyWise.
  ///
  /// In en, this message translates to:
  /// **'Family Wise'**
  String get reports_familyWise;

  /// No description provided for @reports_lastNameWise.
  ///
  /// In en, this message translates to:
  /// **'Last Name Wise'**
  String get reports_lastNameWise;

  /// No description provided for @reports_houseNumberWise.
  ///
  /// In en, this message translates to:
  /// **'House Number Wise'**
  String get reports_houseNumberWise;

  /// No description provided for @reports_nagarWise.
  ///
  /// In en, this message translates to:
  /// **'Nagar Wise'**
  String get reports_nagarWise;

  /// No description provided for @reports_societyWise.
  ///
  /// In en, this message translates to:
  /// **'Society Wise'**
  String get reports_societyWise;

  /// No description provided for @reports_educationWise.
  ///
  /// In en, this message translates to:
  /// **'Education Wise'**
  String get reports_educationWise;

  /// No description provided for @reports_professionWise.
  ///
  /// In en, this message translates to:
  /// **'Profession Wise'**
  String get reports_professionWise;

  /// No description provided for @reports_familySlip.
  ///
  /// In en, this message translates to:
  /// **'Family Slip'**
  String get reports_familySlip;

  /// No description provided for @reports_familyVoting.
  ///
  /// In en, this message translates to:
  /// **'Family Voting List'**
  String get reports_familyVoting;

  /// No description provided for @reports_familyMemberSlip.
  ///
  /// In en, this message translates to:
  /// **'Family Member Slip'**
  String get reports_familyMemberSlip;

  /// No description provided for @reports_duplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate Voters'**
  String get reports_duplicate;

  /// No description provided for @reports_special.
  ///
  /// In en, this message translates to:
  /// **'Special Voters'**
  String get reports_special;

  /// No description provided for @settings_title.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings_title;

  /// No description provided for @settings_language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settings_language;

  /// No description provided for @settings_theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settings_theme;

  /// No description provided for @settings_about.
  ///
  /// In en, this message translates to:
  /// **'About App'**
  String get settings_about;

  /// No description provided for @settings_logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get settings_logout;

  /// No description provided for @common_back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get common_back;

  /// No description provided for @common_save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get common_save;

  /// No description provided for @common_cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get common_cancel;

  /// No description provided for @common_delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get common_delete;

  /// No description provided for @common_edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get common_edit;

  /// No description provided for @common_close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get common_close;

  /// No description provided for @common_loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get common_loading;

  /// No description provided for @common_error.
  ///
  /// In en, this message translates to:
  /// **'An error occurred'**
  String get common_error;

  /// No description provided for @common_retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get common_retry;

  /// No description provided for @common_noData.
  ///
  /// In en, this message translates to:
  /// **'No data available'**
  String get common_noData;

  /// No description provided for @common_export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get common_export;

  /// No description provided for @common_search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get common_search;

  /// No description provided for @common_filter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get common_filter;

  /// No description provided for @common_total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get common_total;

  /// No description provided for @voter_id.
  ///
  /// In en, this message translates to:
  /// **'Voter ID'**
  String get voter_id;

  /// No description provided for @voter_name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get voter_name;

  /// No description provided for @voter_age.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get voter_age;

  /// No description provided for @voter_gender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get voter_gender;

  /// No description provided for @voter_address.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get voter_address;

  /// No description provided for @voter_mobile.
  ///
  /// In en, this message translates to:
  /// **'Mobile'**
  String get voter_mobile;

  /// No description provided for @voter_caste.
  ///
  /// In en, this message translates to:
  /// **'Caste'**
  String get voter_caste;

  /// No description provided for @voter_education.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get voter_education;

  /// No description provided for @voter_profession.
  ///
  /// In en, this message translates to:
  /// **'Profession'**
  String get voter_profession;

  /// No description provided for @voter_partNo.
  ///
  /// In en, this message translates to:
  /// **'Part No'**
  String get voter_partNo;

  /// No description provided for @voter_sectionNo.
  ///
  /// In en, this message translates to:
  /// **'Section No'**
  String get voter_sectionNo;

  /// No description provided for @voter_boothAddress.
  ///
  /// In en, this message translates to:
  /// **'Booth Address'**
  String get voter_boothAddress;

  /// No description provided for @voter_houseNumber.
  ///
  /// In en, this message translates to:
  /// **'House Number'**
  String get voter_houseNumber;

  /// No description provided for @voter_nagar.
  ///
  /// In en, this message translates to:
  /// **'Nagar'**
  String get voter_nagar;

  /// No description provided for @voter_society.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get voter_society;

  /// No description provided for @language_english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get language_english;

  /// No description provided for @language_marathi.
  ///
  /// In en, this message translates to:
  /// **'मराठी'**
  String get language_marathi;

  /// No description provided for @language_tamil.
  ///
  /// In en, this message translates to:
  /// **'தமிழ்'**
  String get language_tamil;

  /// No description provided for @reports_nameWise.
  ///
  /// In en, this message translates to:
  /// **'Name Wise'**
  String get reports_nameWise;

  /// No description provided for @reports_alphabetical.
  ///
  /// In en, this message translates to:
  /// **'Alphabetical'**
  String get reports_alphabetical;

  /// No description provided for @reports_boothWise.
  ///
  /// In en, this message translates to:
  /// **'Booth Wise'**
  String get reports_boothWise;

  /// No description provided for @reports_ageWise.
  ///
  /// In en, this message translates to:
  /// **'Age Wise'**
  String get reports_ageWise;

  /// No description provided for @reports_mobileWise.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number Wise'**
  String get reports_mobileWise;

  /// No description provided for @reports_favourWise.
  ///
  /// In en, this message translates to:
  /// **'Favour Wise'**
  String get reports_favourWise;

  /// No description provided for @reports_deadVoters.
  ///
  /// In en, this message translates to:
  /// **'Dead Voters'**
  String get reports_deadVoters;

  /// No description provided for @reports_birthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get reports_birthday;

  /// No description provided for @reports_roleWise.
  ///
  /// In en, this message translates to:
  /// **'Role Wise'**
  String get reports_roleWise;

  /// No description provided for @reports_nonVoters.
  ///
  /// In en, this message translates to:
  /// **'Non Voters'**
  String get reports_nonVoters;

  /// No description provided for @reports_visited.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get reports_visited;

  /// No description provided for @reports_partyWorker.
  ///
  /// In en, this message translates to:
  /// **'Party Worker'**
  String get reports_partyWorker;

  /// No description provided for @reports_prabhagWise.
  ///
  /// In en, this message translates to:
  /// **'Prabhag Wise'**
  String get reports_prabhagWise;

  /// No description provided for @greeting_morning.
  ///
  /// In en, this message translates to:
  /// **'Good Morning,'**
  String get greeting_morning;

  /// No description provided for @greeting_afternoon.
  ///
  /// In en, this message translates to:
  /// **'Good Afternoon,'**
  String get greeting_afternoon;

  /// No description provided for @greeting_evening.
  ///
  /// In en, this message translates to:
  /// **'Good Evening,'**
  String get greeting_evening;

  /// No description provided for @dashboard_totalVoters.
  ///
  /// In en, this message translates to:
  /// **'Total Voters'**
  String get dashboard_totalVoters;

  /// No description provided for @dashboard_votedToday.
  ///
  /// In en, this message translates to:
  /// **'Voted Today'**
  String get dashboard_votedToday;

  /// No description provided for @dashboard_adminActions.
  ///
  /// In en, this message translates to:
  /// **'Administrative Actions'**
  String get dashboard_adminActions;

  /// No description provided for @dashboard_adminActionsDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage your voter data efficiently'**
  String get dashboard_adminActionsDesc;

  /// No description provided for @dashboard_reportsDesc.
  ///
  /// In en, this message translates to:
  /// **'All reports'**
  String get dashboard_reportsDesc;

  /// No description provided for @dashboard_searchDesc.
  ///
  /// In en, this message translates to:
  /// **'Find by name/ID'**
  String get dashboard_searchDesc;

  /// No description provided for @dashboard_usersDesc.
  ///
  /// In en, this message translates to:
  /// **'Manage users'**
  String get dashboard_usersDesc;

  /// No description provided for @dashboard_statisticsDesc.
  ///
  /// In en, this message translates to:
  /// **'View stats'**
  String get dashboard_statisticsDesc;

  /// No description provided for @dashboard_surveyDesc.
  ///
  /// In en, this message translates to:
  /// **'Conduct survey'**
  String get dashboard_surveyDesc;

  /// No description provided for @dashboard_queryDesc.
  ///
  /// In en, this message translates to:
  /// **'Custom queries'**
  String get dashboard_queryDesc;

  /// No description provided for @dashboard_aboutDesc.
  ///
  /// In en, this message translates to:
  /// **'App info'**
  String get dashboard_aboutDesc;

  /// No description provided for @dashboard_mapDesc.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get dashboard_mapDesc;

  /// No description provided for @dashboard_officialUser.
  ///
  /// In en, this message translates to:
  /// **'Official User'**
  String get dashboard_officialUser;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'hi', 'mr', 'ta'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'hi':
      return AppLocalizationsHi();
    case 'mr':
      return AppLocalizationsMr();
    case 'ta':
      return AppLocalizationsTa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
