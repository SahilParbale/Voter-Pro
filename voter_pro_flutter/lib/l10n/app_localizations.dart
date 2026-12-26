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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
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
  /// **'Votors Pro'**
  String get appName;

  /// No description provided for @login_welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome Back'**
  String get login_welcome;

  /// No description provided for @login_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to continue to Votors Pro'**
  String get login_subtitle;

  /// No description provided for @login_portalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Official Administrative Portal'**
  String get login_portalSubtitle;

  /// No description provided for @login_authorizedOnly.
  ///
  /// In en, this message translates to:
  /// **'Authorized Access Only'**
  String get login_authorizedOnly;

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

  /// No description provided for @login_nameRequired.
  ///
  /// In en, this message translates to:
  /// **'Name is required'**
  String get login_nameRequired;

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

  /// No description provided for @login_mobileRequired.
  ///
  /// In en, this message translates to:
  /// **'Mobile number is required'**
  String get login_mobileRequired;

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

  /// No description provided for @login_keyRequired.
  ///
  /// In en, this message translates to:
  /// **'Security key is required'**
  String get login_keyRequired;

  /// No description provided for @login_submit.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get login_submit;

  /// No description provided for @login_authenticate.
  ///
  /// In en, this message translates to:
  /// **'Authenticate'**
  String get login_authenticate;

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
  /// **'Invalid Activation Key. Please enter the correct key.'**
  String get login_invalidKey;

  /// No description provided for @login_copyright.
  ///
  /// In en, this message translates to:
  /// **'© {year} Votors Pro Intelligence Systems'**
  String login_copyright(String year);

  /// No description provided for @nav_home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get nav_home;

  /// No description provided for @nav_stats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get nav_stats;

  /// No description provided for @nav_users.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get nav_users;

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

  /// No description provided for @dashboard_boothMgt.
  ///
  /// In en, this message translates to:
  /// **'Booth Management'**
  String get dashboard_boothMgt;

  /// No description provided for @dashboard_boothMgtDesc.
  ///
  /// In en, this message translates to:
  /// **'Polling progress, pending & family voting'**
  String get dashboard_boothMgtDesc;

  /// No description provided for @dashboard_electionMgt.
  ///
  /// In en, this message translates to:
  /// **'Election Management'**
  String get dashboard_electionMgt;

  /// No description provided for @dashboard_electionMgtDesc.
  ///
  /// In en, this message translates to:
  /// **'Allocations, favour, problems & outreach'**
  String get dashboard_electionMgtDesc;

  /// No description provided for @dashboard_logout.
  ///
  /// In en, this message translates to:
  /// **'Logout'**
  String get dashboard_logout;

  /// No description provided for @dashboard_bannerNotFound.
  ///
  /// In en, this message translates to:
  /// **'Banner {number} not found'**
  String dashboard_bannerNotFound(String number);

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

  /// No description provided for @search_showingRecords.
  ///
  /// In en, this message translates to:
  /// **'SHOWING {count} RECORDS'**
  String search_showingRecords(String count);

  /// No description provided for @reports_title.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports_title;

  /// No description provided for @reports_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Generate powerful insights and analytics.'**
  String get reports_subtitle;

  /// No description provided for @reports_searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search reports...'**
  String get reports_searchPlaceholder;

  /// No description provided for @reports_noReportsFound.
  ///
  /// In en, this message translates to:
  /// **'No reports found.'**
  String get reports_noReportsFound;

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
  /// **'Family Wise Slip'**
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

  /// No description provided for @common_ok.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get common_ok;

  /// No description provided for @common_done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get common_done;

  /// No description provided for @common_select.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get common_select;

  /// No description provided for @common_others.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get common_others;

  /// No description provided for @common_requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get common_requiredField;

  /// No description provided for @common_comingSoonInProgress.
  ///
  /// In en, this message translates to:
  /// **'Coming soon — implementation in progress'**
  String get common_comingSoonInProgress;

  /// No description provided for @common_errorWithDetails.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String common_errorWithDetails(String error);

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

  /// No description provided for @gender_male.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get gender_male;

  /// No description provided for @gender_female.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get gender_female;

  /// No description provided for @gender_other.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get gender_other;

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

  /// No description provided for @voter_ageYears.
  ///
  /// In en, this message translates to:
  /// **'{age} YRS'**
  String voter_ageYears(String age);

  /// No description provided for @voter_partChip.
  ///
  /// In en, this message translates to:
  /// **'PART {partNo}'**
  String voter_partChip(String partNo);

  /// No description provided for @voter_personalInfo.
  ///
  /// In en, this message translates to:
  /// **'Personal Information'**
  String get voter_personalInfo;

  /// No description provided for @voter_detailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Voter Details'**
  String get voter_detailsTitle;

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

  /// No description provided for @language_hindi.
  ///
  /// In en, this message translates to:
  /// **'हिंदी'**
  String get language_hindi;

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

  /// No description provided for @stats_exportComingSoon.
  ///
  /// In en, this message translates to:
  /// **'Export functionality coming soon'**
  String get stats_exportComingSoon;

  /// No description provided for @stats_rpcErrorText.
  ///
  /// In en, this message translates to:
  /// **'Error loading statistics. Please try again.'**
  String get stats_rpcErrorText;

  /// No description provided for @stats_totalBooths.
  ///
  /// In en, this message translates to:
  /// **'Total Booths'**
  String get stats_totalBooths;

  /// No description provided for @stats_tabAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get stats_tabAge;

  /// No description provided for @stats_tabGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get stats_tabGender;

  /// No description provided for @stats_tabCounters.
  ///
  /// In en, this message translates to:
  /// **'Counters'**
  String get stats_tabCounters;

  /// No description provided for @stats_noAgeData.
  ///
  /// In en, this message translates to:
  /// **'No age data available'**
  String get stats_noAgeData;

  /// No description provided for @stats_ageDistribution.
  ///
  /// In en, this message translates to:
  /// **'Age Distribution'**
  String get stats_ageDistribution;

  /// No description provided for @stats_years.
  ///
  /// In en, this message translates to:
  /// **'years'**
  String get stats_years;

  /// No description provided for @stats_noGenderData.
  ///
  /// In en, this message translates to:
  /// **'No gender data available'**
  String get stats_noGenderData;

  /// No description provided for @stats_genderDistribution.
  ///
  /// In en, this message translates to:
  /// **'Gender Distribution'**
  String get stats_genderDistribution;

  /// No description provided for @stats_comingSoonTitle.
  ///
  /// In en, this message translates to:
  /// **'Coming Soon'**
  String get stats_comingSoonTitle;

  /// No description provided for @stats_comingSoonDesc.
  ///
  /// In en, this message translates to:
  /// **'Advanced analytics will be available in the next update.'**
  String get stats_comingSoonDesc;

  /// No description provided for @users_error.
  ///
  /// In en, this message translates to:
  /// **'Error loading users. Please try again.'**
  String get users_error;

  /// No description provided for @users_permissionsTitle.
  ///
  /// In en, this message translates to:
  /// **'User Permissions'**
  String get users_permissionsTitle;

  /// No description provided for @users_unknownUser.
  ///
  /// In en, this message translates to:
  /// **'Unknown User'**
  String get users_unknownUser;

  /// No description provided for @users_availablePermissions.
  ///
  /// In en, this message translates to:
  /// **'Available Permissions'**
  String get users_availablePermissions;

  /// No description provided for @users_permDashboard.
  ///
  /// In en, this message translates to:
  /// **'Dashboard Access'**
  String get users_permDashboard;

  /// No description provided for @users_permReport.
  ///
  /// In en, this message translates to:
  /// **'Report Generation'**
  String get users_permReport;

  /// No description provided for @users_permUserMgmt.
  ///
  /// In en, this message translates to:
  /// **'User Management'**
  String get users_permUserMgmt;

  /// No description provided for @users_permSurvey.
  ///
  /// In en, this message translates to:
  /// **'Survey Creation'**
  String get users_permSurvey;

  /// No description provided for @users_permExport.
  ///
  /// In en, this message translates to:
  /// **'Data Export'**
  String get users_permExport;

  /// No description provided for @users_permSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings Access'**
  String get users_permSettings;

  /// No description provided for @users_permissionsSaved.
  ///
  /// In en, this message translates to:
  /// **'Permissions saved successfully'**
  String get users_permissionsSaved;

  /// No description provided for @users_searchPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Search for users...'**
  String get users_searchPlaceholder;

  /// No description provided for @users_noUsersFound.
  ///
  /// In en, this message translates to:
  /// **'No Users Found'**
  String get users_noUsersFound;

  /// No description provided for @users_unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get users_unknown;

  /// No description provided for @users_notProvided.
  ///
  /// In en, this message translates to:
  /// **'Not provided'**
  String get users_notProvided;

  /// No description provided for @users_statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get users_statusActive;

  /// No description provided for @users_email.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get users_email;

  /// No description provided for @users_lastLogin.
  ///
  /// In en, this message translates to:
  /// **'Last Login'**
  String get users_lastLogin;

  /// No description provided for @users_btnAccess.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get users_btnAccess;

  /// No description provided for @users_btnActivity.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get users_btnActivity;

  /// No description provided for @settings_savedSuccessfully.
  ///
  /// In en, this message translates to:
  /// **'Settings saved successfully'**
  String get settings_savedSuccessfully;

  /// No description provided for @settings_tabGeneral.
  ///
  /// In en, this message translates to:
  /// **'GENERAL'**
  String get settings_tabGeneral;

  /// No description provided for @settings_tabNotifications.
  ///
  /// In en, this message translates to:
  /// **'NOTIFICATIONS'**
  String get settings_tabNotifications;

  /// No description provided for @settings_tabSecurity.
  ///
  /// In en, this message translates to:
  /// **'SECURITY'**
  String get settings_tabSecurity;

  /// No description provided for @settings_tabData.
  ///
  /// In en, this message translates to:
  /// **'DATA'**
  String get settings_tabData;

  /// No description provided for @settings_generalTitle.
  ///
  /// In en, this message translates to:
  /// **'General Settings'**
  String get settings_generalTitle;

  /// No description provided for @settings_appNameField.
  ///
  /// In en, this message translates to:
  /// **'App Name'**
  String get settings_appNameField;

  /// No description provided for @settings_appNameValue.
  ///
  /// In en, this message translates to:
  /// **'Voter Management System'**
  String get settings_appNameValue;

  /// No description provided for @settings_orgField.
  ///
  /// In en, this message translates to:
  /// **'Organization'**
  String get settings_orgField;

  /// No description provided for @settings_orgValue.
  ///
  /// In en, this message translates to:
  /// **'Political Party Organization'**
  String get settings_orgValue;

  /// No description provided for @settings_themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light Theme'**
  String get settings_themeLight;

  /// No description provided for @settings_themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get settings_themeDark;

  /// No description provided for @settings_themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System Default'**
  String get settings_themeSystem;

  /// No description provided for @settings_notifTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settings_notifTitle;

  /// No description provided for @settings_notifPush.
  ///
  /// In en, this message translates to:
  /// **'Push Notifications'**
  String get settings_notifPush;

  /// No description provided for @settings_notifPushDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive push alerts on device'**
  String get settings_notifPushDesc;

  /// No description provided for @settings_notifEmail.
  ///
  /// In en, this message translates to:
  /// **'Email Notifications'**
  String get settings_notifEmail;

  /// No description provided for @settings_notifEmailDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive daily and weekly summaries'**
  String get settings_notifEmailDesc;

  /// No description provided for @settings_notifSms.
  ///
  /// In en, this message translates to:
  /// **'SMS Notifications'**
  String get settings_notifSms;

  /// No description provided for @settings_notifSmsDesc.
  ///
  /// In en, this message translates to:
  /// **'Receive critical alerts via SMS'**
  String get settings_notifSmsDesc;

  /// No description provided for @settings_notifSurvey.
  ///
  /// In en, this message translates to:
  /// **'Survey Reminders'**
  String get settings_notifSurvey;

  /// No description provided for @settings_notifSurveyDesc.
  ///
  /// In en, this message translates to:
  /// **'Get notified about pending surveys'**
  String get settings_notifSurveyDesc;

  /// No description provided for @settings_securityTitle.
  ///
  /// In en, this message translates to:
  /// **'Security'**
  String get settings_securityTitle;

  /// No description provided for @settings_secAutoLogout.
  ///
  /// In en, this message translates to:
  /// **'Auto Logout'**
  String get settings_secAutoLogout;

  /// No description provided for @settings_secAutoLogoutDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically logout after inactivity'**
  String get settings_secAutoLogoutDesc;

  /// No description provided for @settings_secLogoutTime.
  ///
  /// In en, this message translates to:
  /// **'Auto Logout Time'**
  String get settings_secLogoutTime;

  /// No description provided for @settings_time15m.
  ///
  /// In en, this message translates to:
  /// **'15 Minutes'**
  String get settings_time15m;

  /// No description provided for @settings_time30m.
  ///
  /// In en, this message translates to:
  /// **'30 Minutes'**
  String get settings_time30m;

  /// No description provided for @settings_time1h.
  ///
  /// In en, this message translates to:
  /// **'1 Hour'**
  String get settings_time1h;

  /// No description provided for @settings_time2h.
  ///
  /// In en, this message translates to:
  /// **'2 Hours'**
  String get settings_time2h;

  /// No description provided for @settings_sec2FA.
  ///
  /// In en, this message translates to:
  /// **'Two-Factor Authentication'**
  String get settings_sec2FA;

  /// No description provided for @settings_sec2FADesc.
  ///
  /// In en, this message translates to:
  /// **'Require OTP for login'**
  String get settings_sec2FADesc;

  /// No description provided for @settings_secBiometric.
  ///
  /// In en, this message translates to:
  /// **'Biometric Authentication'**
  String get settings_secBiometric;

  /// No description provided for @settings_secBiometricDesc.
  ///
  /// In en, this message translates to:
  /// **'Use fingerprint/face ID'**
  String get settings_secBiometricDesc;

  /// No description provided for @settings_dataTitle.
  ///
  /// In en, this message translates to:
  /// **'Data & Backup'**
  String get settings_dataTitle;

  /// No description provided for @settings_dataAutoBackup.
  ///
  /// In en, this message translates to:
  /// **'Auto Backup'**
  String get settings_dataAutoBackup;

  /// No description provided for @settings_dataAutoBackupDesc.
  ///
  /// In en, this message translates to:
  /// **'Automatically backup data to cloud'**
  String get settings_dataAutoBackupDesc;

  /// No description provided for @settings_dataBackupFreq.
  ///
  /// In en, this message translates to:
  /// **'Backup Frequency'**
  String get settings_dataBackupFreq;

  /// No description provided for @settings_freqHourly.
  ///
  /// In en, this message translates to:
  /// **'Hourly'**
  String get settings_freqHourly;

  /// No description provided for @settings_freqDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get settings_freqDaily;

  /// No description provided for @settings_freqWeekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get settings_freqWeekly;

  /// No description provided for @settings_freqMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get settings_freqMonthly;

  /// No description provided for @settings_dataRetention.
  ///
  /// In en, this message translates to:
  /// **'Data Retention (Days)'**
  String get settings_dataRetention;

  /// No description provided for @settings_dataExportFormat.
  ///
  /// In en, this message translates to:
  /// **'Default Export Format'**
  String get settings_dataExportFormat;

  /// No description provided for @settings_formatExcel.
  ///
  /// In en, this message translates to:
  /// **'Excel (.xlsx)'**
  String get settings_formatExcel;

  /// No description provided for @settings_formatCsv.
  ///
  /// In en, this message translates to:
  /// **'CSV'**
  String get settings_formatCsv;

  /// No description provided for @settings_formatPdf.
  ///
  /// In en, this message translates to:
  /// **'PDF'**
  String get settings_formatPdf;

  /// No description provided for @settings_formatJson.
  ///
  /// In en, this message translates to:
  /// **'JSON'**
  String get settings_formatJson;

  /// No description provided for @settings_dataSyncing.
  ///
  /// In en, this message translates to:
  /// **'Syncing data with cloud...'**
  String get settings_dataSyncing;

  /// No description provided for @settings_dataSyncBtn.
  ///
  /// In en, this message translates to:
  /// **'Sync with Cloud'**
  String get settings_dataSyncBtn;

  /// No description provided for @notification_title.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notification_title;

  /// No description provided for @notification_markAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get notification_markAsRead;

  /// No description provided for @notification_markAsReadSuccess.
  ///
  /// In en, this message translates to:
  /// **'All notifications marked as read'**
  String get notification_markAsReadSuccess;

  /// No description provided for @notification_noNotifications.
  ///
  /// In en, this message translates to:
  /// **'No notifications yet'**
  String get notification_noNotifications;

  /// No description provided for @notification_type_info.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get notification_type_info;

  /// No description provided for @notification_type_success.
  ///
  /// In en, this message translates to:
  /// **'Success'**
  String get notification_type_success;

  /// No description provided for @notification_type_warning.
  ///
  /// In en, this message translates to:
  /// **'Warning'**
  String get notification_type_warning;

  /// No description provided for @notification_type_event.
  ///
  /// In en, this message translates to:
  /// **'Event'**
  String get notification_type_event;

  /// No description provided for @notification_ago_m.
  ///
  /// In en, this message translates to:
  /// **'m ago'**
  String get notification_ago_m;

  /// No description provided for @notification_ago_h.
  ///
  /// In en, this message translates to:
  /// **'h ago'**
  String get notification_ago_h;

  /// No description provided for @notification_ago_d.
  ///
  /// In en, this message translates to:
  /// **'d ago'**
  String get notification_ago_d;

  /// No description provided for @notification_item1Title.
  ///
  /// In en, this message translates to:
  /// **'New Voter Added'**
  String get notification_item1Title;

  /// No description provided for @notification_item1Msg.
  ///
  /// In en, this message translates to:
  /// **'A new voter has been registered in Ward {ward}.'**
  String notification_item1Msg(String ward);

  /// No description provided for @notification_item2Title.
  ///
  /// In en, this message translates to:
  /// **'Survey Completed'**
  String get notification_item2Title;

  /// No description provided for @notification_item2Msg.
  ///
  /// In en, this message translates to:
  /// **'The booth-level survey for Booth {booth} is now complete.'**
  String notification_item2Msg(String booth);

  /// No description provided for @notification_item3Title.
  ///
  /// In en, this message translates to:
  /// **'System Update'**
  String get notification_item3Title;

  /// No description provided for @notification_item3Msg.
  ///
  /// In en, this message translates to:
  /// **'Application version {version} is now available for download.'**
  String notification_item3Msg(String version);

  /// No description provided for @notification_item4Title.
  ///
  /// In en, this message translates to:
  /// **'Meeting Reminder'**
  String get notification_item4Title;

  /// No description provided for @notification_item4Msg.
  ///
  /// In en, this message translates to:
  /// **'Party worker meeting scheduled for tomorrow at {time}.'**
  String notification_item4Msg(String time);

  /// No description provided for @notification_time10Am.
  ///
  /// In en, this message translates to:
  /// **'10 AM'**
  String get notification_time10Am;

  /// No description provided for @about_companyName.
  ///
  /// In en, this message translates to:
  /// **'CodeCraft Solutions'**
  String get about_companyName;

  /// No description provided for @about_experienceBadge.
  ///
  /// In en, this message translates to:
  /// **'{years}+ Years Experience'**
  String about_experienceBadge(String years);

  /// No description provided for @about_description.
  ///
  /// In en, this message translates to:
  /// **'At CodeCraft Solutions, we build scalable web, mobile, AI, and enterprise software tailored to solve real problems and drive business growth.\n\nWith {years}+ years of engineering craft, our 6-step delivery approach spans Discover → Plan → Design → Develop → Deploy → Support.\n\nCore Values: Simplicity • Quality • Collaboration • Ownership • Impact'**
  String about_description(String years, String candidates);

  /// No description provided for @about_softwareTitle.
  ///
  /// In en, this message translates to:
  /// **'Products & Solutions'**
  String get about_softwareTitle;

  /// No description provided for @about_softwareIntro.
  ///
  /// In en, this message translates to:
  /// **'CodeCraft Solutions designs and delivers scalable proprietary products for civic, election, AI, and enterprise operations:'**
  String get about_softwareIntro;

  /// No description provided for @about_software1.
  ///
  /// In en, this message translates to:
  /// **'Krishnaniti — Political Management Platform (Web / Cloud)'**
  String get about_software1;

  /// No description provided for @about_software2.
  ///
  /// In en, this message translates to:
  /// **'Voter Connect Pro — Election Management App (Android / iOS)'**
  String get about_software2;

  /// No description provided for @about_software3.
  ///
  /// In en, this message translates to:
  /// **'BuildVision AI — 3D / AR / VR Construction Tech'**
  String get about_software3;

  /// No description provided for @about_software4.
  ///
  /// In en, this message translates to:
  /// **'LedgerOS — Cloud Business Management & ERP'**
  String get about_software4;

  /// No description provided for @about_servicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Our Services'**
  String get about_servicesTitle;

  /// No description provided for @about_servicesDesc.
  ///
  /// In en, this message translates to:
  /// **'From Software Engineering, System Architecture & UI/UX Design to Custom Web & Mobile Apps, AI & Automation Solutions, and Cloud Deployment & 24/7 Support — we deliver end-to-end digital innovation under one roof.'**
  String get about_servicesDesc;

  /// No description provided for @about_contactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact Us'**
  String get about_contactUs;

  /// No description provided for @about_office.
  ///
  /// In en, this message translates to:
  /// **'Pune Headquarters'**
  String get about_office;

  /// No description provided for @about_officeAddress.
  ///
  /// In en, this message translates to:
  /// **'Vinayak, Flat No. 1/13, Ground Floor, Prabhat Road Lane No. 10, Near Sanjeevan Ayurved, Deccan, Pune 411004, Maharashtra'**
  String get about_officeAddress;

  /// No description provided for @about_copyright.
  ///
  /// In en, this message translates to:
  /// **'© {year} CodeCraft Solutions. All rights reserved.'**
  String about_copyright(String year);

  /// No description provided for @query_userNotSynced.
  ///
  /// In en, this message translates to:
  /// **'User not synced to database yet.'**
  String get query_userNotSynced;

  /// No description provided for @query_errorFetching.
  ///
  /// In en, this message translates to:
  /// **'Error fetching queries: {error}'**
  String query_errorFetching(String error);

  /// No description provided for @query_fillRequired.
  ///
  /// In en, this message translates to:
  /// **'Please fill all required fields'**
  String get query_fillRequired;

  /// No description provided for @query_submitSuccess.
  ///
  /// In en, this message translates to:
  /// **'Query submitted successfully!'**
  String get query_submitSuccess;

  /// No description provided for @query_errorSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Error submitting query: {error}'**
  String query_errorSubmitting(String error);

  /// No description provided for @query_submitTab.
  ///
  /// In en, this message translates to:
  /// **'Submit Query'**
  String get query_submitTab;

  /// No description provided for @query_myQueriesTab.
  ///
  /// In en, this message translates to:
  /// **'My Queries'**
  String get query_myQueriesTab;

  /// No description provided for @query_submitNewTitle.
  ///
  /// In en, this message translates to:
  /// **'Submit New Query'**
  String get query_submitNewTitle;

  /// No description provided for @query_titleLabel.
  ///
  /// In en, this message translates to:
  /// **'Query Title'**
  String get query_titleLabel;

  /// No description provided for @query_titleHint.
  ///
  /// In en, this message translates to:
  /// **'Brief title for your query'**
  String get query_titleHint;

  /// No description provided for @query_categoryLabel.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get query_categoryLabel;

  /// No description provided for @query_priorityLabel.
  ///
  /// In en, this message translates to:
  /// **'Priority'**
  String get query_priorityLabel;

  /// No description provided for @query_descriptionLabel.
  ///
  /// In en, this message translates to:
  /// **'Detailed Description'**
  String get query_descriptionLabel;

  /// No description provided for @query_descriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Please describe your query in detail...'**
  String get query_descriptionHint;

  /// No description provided for @query_submitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting...'**
  String get query_submitting;

  /// No description provided for @query_noQueriesFound.
  ///
  /// In en, this message translates to:
  /// **'No Queries Found'**
  String get query_noQueriesFound;

  /// No description provided for @query_noQueriesDesc.
  ///
  /// In en, this message translates to:
  /// **'You have not submitted any queries yet.'**
  String get query_noQueriesDesc;

  /// No description provided for @query_submitFirst.
  ///
  /// In en, this message translates to:
  /// **'Submit First Query'**
  String get query_submitFirst;

  /// No description provided for @query_noTitle.
  ///
  /// In en, this message translates to:
  /// **'No Title'**
  String get query_noTitle;

  /// No description provided for @query_generalCategory.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get query_generalCategory;

  /// No description provided for @query_officialResponse.
  ///
  /// In en, this message translates to:
  /// **'Official Response'**
  String get query_officialResponse;

  /// No description provided for @query_catBug.
  ///
  /// In en, this message translates to:
  /// **'Bug'**
  String get query_catBug;

  /// No description provided for @query_catFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get query_catFeature;

  /// No description provided for @query_catEnhancement.
  ///
  /// In en, this message translates to:
  /// **'Enhancement'**
  String get query_catEnhancement;

  /// No description provided for @query_catSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get query_catSupport;

  /// No description provided for @query_prioLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get query_prioLow;

  /// No description provided for @query_prioMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get query_prioMedium;

  /// No description provided for @query_prioHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get query_prioHigh;

  /// No description provided for @query_prioCritical.
  ///
  /// In en, this message translates to:
  /// **'Critical'**
  String get query_prioCritical;

  /// No description provided for @query_statusUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Under Review'**
  String get query_statusUnderReview;

  /// No description provided for @query_statusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get query_statusInProgress;

  /// No description provided for @query_statusCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get query_statusCompleted;

  /// No description provided for @survey_submitSuccess.
  ///
  /// In en, this message translates to:
  /// **'Survey submitted successfully!'**
  String get survey_submitSuccess;

  /// No description provided for @survey_newBtn.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get survey_newBtn;

  /// No description provided for @survey_tabNonVoter.
  ///
  /// In en, this message translates to:
  /// **'Non Voter'**
  String get survey_tabNonVoter;

  /// No description provided for @survey_tabNameWise.
  ///
  /// In en, this message translates to:
  /// **'Name Wise'**
  String get survey_tabNameWise;

  /// No description provided for @survey_tabSocietyWise.
  ///
  /// In en, this message translates to:
  /// **'Society Wise'**
  String get survey_tabSocietyWise;

  /// No description provided for @survey_nameWiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Name Wise Survey'**
  String get survey_nameWiseTitle;

  /// No description provided for @survey_societyWiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Society Wise Survey'**
  String get survey_societyWiseTitle;

  /// No description provided for @survey_noSurveys.
  ///
  /// In en, this message translates to:
  /// **'No Surveys Available'**
  String get survey_noSurveys;

  /// No description provided for @survey_noSurveysDesc.
  ///
  /// In en, this message translates to:
  /// **'Click the Add button to create a new survey'**
  String get survey_noSurveysDesc;

  /// No description provided for @survey_createBtn.
  ///
  /// In en, this message translates to:
  /// **'Create Survey'**
  String get survey_createBtn;

  /// No description provided for @survey_recentActivity.
  ///
  /// In en, this message translates to:
  /// **'Recent Survey Activity'**
  String get survey_recentActivity;

  /// No description provided for @survey_comingSoonDesc.
  ///
  /// In en, this message translates to:
  /// **'This feature is coming soon.'**
  String get survey_comingSoonDesc;

  /// No description provided for @survey_formTitle.
  ///
  /// In en, this message translates to:
  /// **'Non-Voter Survey Form'**
  String get survey_formTitle;

  /// No description provided for @survey_voterNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Voter Name *'**
  String get survey_voterNameRequired;

  /// No description provided for @survey_mobileRequired.
  ///
  /// In en, this message translates to:
  /// **'Mobile Number *'**
  String get survey_mobileRequired;

  /// No description provided for @survey_addressRequired.
  ///
  /// In en, this message translates to:
  /// **'Complete Address *'**
  String get survey_addressRequired;

  /// No description provided for @survey_politicalPreference.
  ///
  /// In en, this message translates to:
  /// **'Political Preference'**
  String get survey_politicalPreference;

  /// No description provided for @survey_likelyToVote.
  ///
  /// In en, this message translates to:
  /// **'Likely to Vote'**
  String get survey_likelyToVote;

  /// No description provided for @survey_issuesConcerns.
  ///
  /// In en, this message translates to:
  /// **'Main Issues/Concerns'**
  String get survey_issuesConcerns;

  /// No description provided for @survey_suggestions.
  ///
  /// In en, this message translates to:
  /// **'Suggestions'**
  String get survey_suggestions;

  /// No description provided for @survey_submitBtn.
  ///
  /// In en, this message translates to:
  /// **'Submit Survey'**
  String get survey_submitBtn;

  /// No description provided for @survey_partyA.
  ///
  /// In en, this message translates to:
  /// **'Party A'**
  String get survey_partyA;

  /// No description provided for @survey_partyB.
  ///
  /// In en, this message translates to:
  /// **'Party B'**
  String get survey_partyB;

  /// No description provided for @survey_independent.
  ///
  /// In en, this message translates to:
  /// **'Independent'**
  String get survey_independent;

  /// No description provided for @survey_undecided.
  ///
  /// In en, this message translates to:
  /// **'Undecided'**
  String get survey_undecided;

  /// No description provided for @survey_definitely.
  ///
  /// In en, this message translates to:
  /// **'Definitely'**
  String get survey_definitely;

  /// No description provided for @survey_probably.
  ///
  /// In en, this message translates to:
  /// **'Probably'**
  String get survey_probably;

  /// No description provided for @survey_maybe.
  ///
  /// In en, this message translates to:
  /// **'Maybe'**
  String get survey_maybe;

  /// No description provided for @survey_unlikely.
  ///
  /// In en, this message translates to:
  /// **'Unlikely'**
  String get survey_unlikely;

  /// No description provided for @survey_mockName1.
  ///
  /// In en, this message translates to:
  /// **'Raj Kumar Sharma'**
  String get survey_mockName1;

  /// No description provided for @survey_mockName2.
  ///
  /// In en, this message translates to:
  /// **'Sunita Devi'**
  String get survey_mockName2;

  /// No description provided for @survey_mockName3.
  ///
  /// In en, this message translates to:
  /// **'Amit Verma'**
  String get survey_mockName3;

  /// No description provided for @survey_hoursAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} hours ago'**
  String survey_hoursAgo(String count);

  /// No description provided for @survey_dayAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} day ago'**
  String survey_dayAgo(String count);

  /// No description provided for @survey_daysAgo.
  ///
  /// In en, this message translates to:
  /// **'{count} days ago'**
  String survey_daysAgo(String count);

  /// No description provided for @survey_completedVolunteer.
  ///
  /// In en, this message translates to:
  /// **'Completed by Volunteer'**
  String get survey_completedVolunteer;

  /// No description provided for @survey_completedFieldWorker.
  ///
  /// In en, this message translates to:
  /// **'Completed by Field Worker'**
  String get survey_completedFieldWorker;

  /// No description provided for @survey_statusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get survey_statusPending;

  /// No description provided for @survey_genericFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Survey Form'**
  String get survey_genericFormTitle;

  /// No description provided for @scanner_imageSelected.
  ///
  /// In en, this message translates to:
  /// **'Image Selected'**
  String get scanner_imageSelected;

  /// No description provided for @scanner_galleryNote.
  ///
  /// In en, this message translates to:
  /// **'Selected image from: {path}\n\nNote: Image processing for OCR/QR is not implemented for gallery yet.'**
  String scanner_galleryNote(String path);

  /// No description provided for @scanner_scannedData.
  ///
  /// In en, this message translates to:
  /// **'Scanned Data'**
  String get scanner_scannedData;

  /// No description provided for @scanner_scanAgain.
  ///
  /// In en, this message translates to:
  /// **'Scan Again'**
  String get scanner_scanAgain;

  /// No description provided for @scanner_title.
  ///
  /// In en, this message translates to:
  /// **'Document Scanner'**
  String get scanner_title;

  /// No description provided for @scanner_placeFrame.
  ///
  /// In en, this message translates to:
  /// **'Place document inside the frame'**
  String get scanner_placeFrame;

  /// No description provided for @scanner_gallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get scanner_gallery;

  /// No description provided for @scanner_flash.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get scanner_flash;

  /// No description provided for @map_selectedCoords.
  ///
  /// In en, this message translates to:
  /// **'Selected: {lat}, {lng}'**
  String map_selectedCoords(String lat, String lng);

  /// No description provided for @map_directions.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get map_directions;

  /// No description provided for @map_wardTitle.
  ///
  /// In en, this message translates to:
  /// **'Ward {ward} Map'**
  String map_wardTitle(String ward);

  /// No description provided for @map_tapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap map to view coordinates/location details.'**
  String get map_tapHint;

  /// No description provided for @map_traceTools.
  ///
  /// In en, this message translates to:
  /// **'Trace Tools'**
  String get map_traceTools;

  /// No description provided for @map_startTracing.
  ///
  /// In en, this message translates to:
  /// **'Start Manual Tracing'**
  String get map_startTracing;

  /// No description provided for @map_pointsPrompt.
  ///
  /// In en, this message translates to:
  /// **'Click map to add points.\nPoints: {count}'**
  String map_pointsPrompt(String count);

  /// No description provided for @map_stopTracing.
  ///
  /// In en, this message translates to:
  /// **'Stop Tracing'**
  String get map_stopTracing;

  /// No description provided for @map_undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get map_undo;

  /// No description provided for @map_clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get map_clear;

  /// No description provided for @group_errorLoadingVoters.
  ///
  /// In en, this message translates to:
  /// **'Error loading voters: {error}'**
  String group_errorLoadingVoters(String error);

  /// No description provided for @group_allAcNumbers.
  ///
  /// In en, this message translates to:
  /// **'All AC Numbers'**
  String get group_allAcNumbers;

  /// No description provided for @group_acNumber.
  ///
  /// In en, this message translates to:
  /// **'AC Number {ac}'**
  String group_acNumber(String ac);

  /// No description provided for @group_totalCategories.
  ///
  /// In en, this message translates to:
  /// **'TOTAL CATEGORIES: {count}'**
  String group_totalCategories(String count);

  /// No description provided for @group_rpcError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}\nMake sure the RPC exists in Supabase.'**
  String group_rpcError(String error);

  /// No description provided for @group_searchAddress.
  ///
  /// In en, this message translates to:
  /// **'Search Address...'**
  String get group_searchAddress;

  /// No description provided for @group_searchBooth.
  ///
  /// In en, this message translates to:
  /// **'Search Booth...'**
  String get group_searchBooth;

  /// No description provided for @group_searchCaste.
  ///
  /// In en, this message translates to:
  /// **'Search Caste...'**
  String get group_searchCaste;

  /// No description provided for @group_searchEducation.
  ///
  /// In en, this message translates to:
  /// **'Search Education...'**
  String get group_searchEducation;

  /// No description provided for @group_searchHouseNumber.
  ///
  /// In en, this message translates to:
  /// **'Search House Number...'**
  String get group_searchHouseNumber;

  /// No description provided for @group_searchLastName.
  ///
  /// In en, this message translates to:
  /// **'Search Last Name...'**
  String get group_searchLastName;

  /// No description provided for @group_searchNagar.
  ///
  /// In en, this message translates to:
  /// **'Search Nagar...'**
  String get group_searchNagar;

  /// No description provided for @group_searchProfession.
  ///
  /// In en, this message translates to:
  /// **'Search Profession...'**
  String get group_searchProfession;

  /// No description provided for @group_searchSociety.
  ///
  /// In en, this message translates to:
  /// **'Search Society...'**
  String get group_searchSociety;

  /// No description provided for @duplicate_noFound.
  ///
  /// In en, this message translates to:
  /// **'No duplicate voters found'**
  String get duplicate_noFound;

  /// No description provided for @duplicate_relation.
  ///
  /// In en, this message translates to:
  /// **'Relation: {relation}'**
  String duplicate_relation(String relation);

  /// No description provided for @duplicate_serialPart.
  ///
  /// In en, this message translates to:
  /// **'Serial: {serial} | Part: {partNo}'**
  String duplicate_serialPart(String serial, String partNo);

  /// No description provided for @special_removedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Removed successfully'**
  String get special_removedSuccess;

  /// No description provided for @special_errorRemoving.
  ///
  /// In en, this message translates to:
  /// **'Error removing: {error}'**
  String special_errorRemoving(String error);

  /// No description provided for @special_noFound.
  ///
  /// In en, this message translates to:
  /// **'No special voters found'**
  String get special_noFound;

  /// No description provided for @special_voted.
  ///
  /// In en, this message translates to:
  /// **'Voted'**
  String get special_voted;

  /// No description provided for @special_pending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get special_pending;

  /// No description provided for @special_removeTooltip.
  ///
  /// In en, this message translates to:
  /// **'Remove Special Status'**
  String get special_removeTooltip;

  /// No description provided for @special_serial.
  ///
  /// In en, this message translates to:
  /// **'Serial: {serial}'**
  String special_serial(String serial);

  /// No description provided for @special_part.
  ///
  /// In en, this message translates to:
  /// **'Part: {partNo}'**
  String special_part(String partNo);

  /// No description provided for @special_age.
  ///
  /// In en, this message translates to:
  /// **'Age: {age}'**
  String special_age(String age);

  /// No description provided for @special_gender.
  ///
  /// In en, this message translates to:
  /// **'Gender: {gender}'**
  String special_gender(String gender);

  /// No description provided for @special_voting.
  ///
  /// In en, this message translates to:
  /// **'Voting: {status}'**
  String special_voting(String status);

  /// No description provided for @about_brandShort.
  ///
  /// In en, this message translates to:
  /// **'CodeCraft Solutions'**
  String get about_brandShort;

  /// No description provided for @about_overview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get about_overview;

  /// No description provided for @about_phoneCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied {phone}'**
  String about_phoneCopied(String phone);

  /// No description provided for @dashboard_bannerFallback.
  ///
  /// In en, this message translates to:
  /// **'Banner {number}'**
  String dashboard_bannerFallback(String number);

  /// No description provided for @dashboard_liveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get dashboard_liveBadge;

  /// No description provided for @dashboard_logoutConfirm.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to log out of {appName}?'**
  String dashboard_logoutConfirm(String appName);

  /// No description provided for @dashboard_modulesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} modules'**
  String dashboard_modulesCount(String count);

  /// No description provided for @duplicate_allUnique.
  ///
  /// In en, this message translates to:
  /// **'All voter records in the active directory appear unique.'**
  String get duplicate_allUnique;

  /// No description provided for @duplicate_clustersIdentified.
  ///
  /// In en, this message translates to:
  /// **'{count} potential duplicate clusters identified'**
  String duplicate_clustersIdentified(String count);

  /// No description provided for @duplicate_entriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} entries'**
  String duplicate_entriesCount(String count);

  /// No description provided for @duplicate_scanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning voter directory...'**
  String get duplicate_scanning;

  /// No description provided for @duplicate_unableToFetch.
  ///
  /// In en, this message translates to:
  /// **'Unable to fetch duplicate list'**
  String get duplicate_unableToFetch;

  /// No description provided for @familyMemberSlip_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Share digital voting slips by family'**
  String get familyMemberSlip_subtitle;

  /// No description provided for @familyMemberSlip_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Families Available'**
  String get familyMemberSlip_emptyTitle;

  /// No description provided for @familyMemberSlip_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No family clusters are loaded in the directory.'**
  String get familyMemberSlip_emptySubtitle;

  /// No description provided for @familySlip_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Send family slips directly via WhatsApp'**
  String get familySlip_subtitle;

  /// No description provided for @familySlip_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Families Found'**
  String get familySlip_emptyTitle;

  /// No description provided for @familySlip_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No family clusters were found in this directory.'**
  String get familySlip_emptySubtitle;

  /// No description provided for @familyVoting_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Group-wise family voting rolls'**
  String get familyVoting_subtitle;

  /// No description provided for @familyVoting_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No family voting groups found in this directory.'**
  String get familyVoting_emptySubtitle;

  /// No description provided for @familyWise_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse families grouped by surname'**
  String get familyWise_subtitle;

  /// No description provided for @familyWise_emptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Family Groups Found'**
  String get familyWise_emptyTitle;

  /// No description provided for @familyWise_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No family groups match the current filters.'**
  String get familyWise_emptySubtitle;

  /// No description provided for @group_allBoothNumbers.
  ///
  /// In en, this message translates to:
  /// **'All Booth Numbers ({count})'**
  String group_allBoothNumbers(String count);

  /// No description provided for @group_partBoothNumber.
  ///
  /// In en, this message translates to:
  /// **'Part / Booth No. {ac}'**
  String group_partBoothNumber(String ac);

  /// No description provided for @group_categoriesCount.
  ///
  /// In en, this message translates to:
  /// **'{count} categories'**
  String group_categoriesCount(String count);

  /// No description provided for @group_loadingCategories.
  ///
  /// In en, this message translates to:
  /// **'Loading voter categories...'**
  String get group_loadingCategories;

  /// No description provided for @group_noMatchingCategories.
  ///
  /// In en, this message translates to:
  /// **'No Matching Categories'**
  String get group_noMatchingCategories;

  /// No description provided for @group_noMatchingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No groups match your current search or booth filter.'**
  String get group_noMatchingSubtitle;

  /// No description provided for @group_tapCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any category to view filtered voters'**
  String get group_tapCategoryHint;

  /// No description provided for @group_unableToLoadCategories.
  ///
  /// In en, this message translates to:
  /// **'Unable to load categories'**
  String get group_unableToLoadCategories;

  /// No description provided for @group_votersCount.
  ///
  /// In en, this message translates to:
  /// **'{count} voters'**
  String group_votersCount(String count);

  /// No description provided for @language_englishShort.
  ///
  /// In en, this message translates to:
  /// **'EN'**
  String get language_englishShort;

  /// No description provided for @login_encryptedSession.
  ///
  /// In en, this message translates to:
  /// **'{appName} v{version} • Encrypted Session'**
  String login_encryptedSession(String appName, String version);

  /// No description provided for @map_boundaryTools.
  ///
  /// In en, this message translates to:
  /// **'Ward Boundary Tools'**
  String get map_boundaryTools;

  /// No description provided for @map_centerTooltip.
  ///
  /// In en, this message translates to:
  /// **'Center on Ward {ward}'**
  String map_centerTooltip(String ward);

  /// No description provided for @map_customCount.
  ///
  /// In en, this message translates to:
  /// **'Custom ({count})'**
  String map_customCount(String count);

  /// No description provided for @map_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Ward {ward} Boundary & Coordinate Tracing'**
  String map_subtitle(String ward);

  /// No description provided for @map_tapInspectOrTrace.
  ///
  /// In en, this message translates to:
  /// **'Tap map to inspect coordinates or trace a custom zone'**
  String get map_tapInspectOrTrace;

  /// No description provided for @map_tapToPlace.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere on the map to place points ({count} added)'**
  String map_tapToPlace(String count);

  /// No description provided for @map_tracingActive.
  ///
  /// In en, this message translates to:
  /// **'Manual Tracing Active'**
  String get map_tracingActive;

  /// No description provided for @map_wardLabel.
  ///
  /// In en, this message translates to:
  /// **'Ward {ward}'**
  String map_wardLabel(String ward);

  /// No description provided for @notification_allCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'All caught up — no pending alerts'**
  String get notification_allCaughtUp;

  /// No description provided for @notification_unreadAlerts.
  ///
  /// In en, this message translates to:
  /// **'{count} unread alerts'**
  String notification_unreadAlerts(String count);

  /// No description provided for @query_headerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Submit feedback or track official responses'**
  String get query_headerSubtitle;

  /// No description provided for @query_headerTitle.
  ///
  /// In en, this message translates to:
  /// **'Support & Queries'**
  String get query_headerTitle;

  /// No description provided for @reports_catAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get reports_catAll;

  /// No description provided for @reports_catDemographics.
  ///
  /// In en, this message translates to:
  /// **'Demographics'**
  String get reports_catDemographics;

  /// No description provided for @reports_catFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get reports_catFamily;

  /// No description provided for @reports_catLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get reports_catLocation;

  /// No description provided for @reports_catVoterLists.
  ///
  /// In en, this message translates to:
  /// **'Voter Lists'**
  String get reports_catVoterLists;

  /// No description provided for @reports_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No reports match your selected filter or search query.'**
  String get reports_emptySubtitle;

  /// No description provided for @reports_resetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset Filters'**
  String get reports_resetFilters;

  /// No description provided for @scanner_alignFrame.
  ///
  /// In en, this message translates to:
  /// **'Align Voter ID / QR code inside the frame'**
  String get scanner_alignFrame;

  /// No description provided for @scanner_qrTitle.
  ///
  /// In en, this message translates to:
  /// **'QR & ID Scanner'**
  String get scanner_qrTitle;

  /// No description provided for @search_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try refining your search query or booth filters.'**
  String get search_emptySubtitle;

  /// No description provided for @search_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Live filter across 15+ voter attributes'**
  String get search_subtitle;

  /// No description provided for @search_unableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load search directory: {error}'**
  String search_unableToLoad(String error);

  /// No description provided for @settings_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Account, display & application preferences'**
  String get settings_subtitle;

  /// No description provided for @special_emptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'No voters are marked as priority in this booth.'**
  String get special_emptySubtitle;

  /// No description provided for @special_loadingPriority.
  ///
  /// In en, this message translates to:
  /// **'Loading priority voters...'**
  String get special_loadingPriority;

  /// No description provided for @special_priorityCount.
  ///
  /// In en, this message translates to:
  /// **'{count} priority voters'**
  String special_priorityCount(String count);

  /// No description provided for @special_unableToLoad.
  ///
  /// In en, this message translates to:
  /// **'Unable to load priority list'**
  String get special_unableToLoad;

  /// No description provided for @splash_officialPortal.
  ///
  /// In en, this message translates to:
  /// **'Official Electoral Management Portal'**
  String get splash_officialPortal;

  /// No description provided for @splash_version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String splash_version(String version);

  /// No description provided for @stats_ageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Voter count segmented by age brackets'**
  String get stats_ageSubtitle;

  /// No description provided for @stats_genderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Percentage share across male & female voters'**
  String get stats_genderSubtitle;

  /// No description provided for @stats_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Real-time electoral demographics breakdown'**
  String get stats_subtitle;

  /// No description provided for @surveyForm_comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Targeted batch voter survey form is coming in the next update.'**
  String get surveyForm_comingSoon;

  /// No description provided for @surveyForm_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Targeted voter survey workflow'**
  String get surveyForm_subtitle;

  /// No description provided for @survey_dashboardSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Field survey tracking & outreach logs'**
  String get survey_dashboardSubtitle;

  /// No description provided for @survey_formSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture voter outreach & feedback'**
  String get survey_formSubtitle;

  /// No description provided for @survey_latestSubmissions.
  ///
  /// In en, this message translates to:
  /// **'Latest field submissions'**
  String get survey_latestSubmissions;

  /// No description provided for @survey_nameWiseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Name-based field survey workflows are coming soon.'**
  String get survey_nameWiseSubtitle;

  /// No description provided for @survey_newVoterSurvey.
  ///
  /// In en, this message translates to:
  /// **'New Voter Survey'**
  String get survey_newVoterSurvey;

  /// No description provided for @survey_pendingReview.
  ///
  /// In en, this message translates to:
  /// **'Pending Review'**
  String get survey_pendingReview;

  /// No description provided for @survey_societyWiseSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Society-level survey workflows are coming soon.'**
  String get survey_societyWiseSubtitle;

  /// No description provided for @survey_startDesc.
  ///
  /// In en, this message translates to:
  /// **'Record voter preferences, issues, and suggestions directly from the field.'**
  String get survey_startDesc;

  /// No description provided for @survey_startTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a Field Survey'**
  String get survey_startTitle;

  /// No description provided for @users_authorizedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} authorized'**
  String users_authorizedCount(String count);

  /// No description provided for @users_lastActiveOn.
  ///
  /// In en, this message translates to:
  /// **'Last active: {date}'**
  String users_lastActiveOn(String date);

  /// No description provided for @users_noMatchSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No users match your search filter.'**
  String get users_noMatchSubtitle;

  /// No description provided for @users_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Authorized field team & survey logs'**
  String get users_subtitle;

  /// No description provided for @users_surveyLogsFor.
  ///
  /// In en, this message translates to:
  /// **'Survey Logs • {name}'**
  String users_surveyLogsFor(String name);

  /// No description provided for @voter_profileHeader.
  ///
  /// In en, this message translates to:
  /// **'Voter Profile'**
  String get voter_profileHeader;

  /// No description provided for @voter_residentialAddress.
  ///
  /// In en, this message translates to:
  /// **'Residential Address'**
  String get voter_residentialAddress;

  /// No description provided for @voter_serialNo.
  ///
  /// In en, this message translates to:
  /// **'Serial No.'**
  String get voter_serialNo;

  /// No description provided for @voter_valueCopied.
  ///
  /// In en, this message translates to:
  /// **'{label} copied: {value}'**
  String voter_valueCopied(String label, String value);

  /// No description provided for @common_refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get common_refresh;

  /// No description provided for @desktop_portal.
  ///
  /// In en, this message translates to:
  /// **'Desktop Portal'**
  String get desktop_portal;

  /// No description provided for @desktop_fieldFamily.
  ///
  /// In en, this message translates to:
  /// **'Field & Family'**
  String get desktop_fieldFamily;

  /// No description provided for @desktop_collapseSidebar.
  ///
  /// In en, this message translates to:
  /// **'Collapse Sidebar'**
  String get desktop_collapseSidebar;

  /// No description provided for @desktop_expandSidebar.
  ///
  /// In en, this message translates to:
  /// **'Expand Sidebar'**
  String get desktop_expandSidebar;

  /// No description provided for @desktop_administrator.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get desktop_administrator;

  /// No description provided for @desktop_portalSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{appName} Portal • {date}'**
  String desktop_portalSubtitle(String appName, String date);

  /// No description provided for @desktop_quickJumpShort.
  ///
  /// In en, this message translates to:
  /// **'Quick jump...'**
  String get desktop_quickJumpShort;

  /// No description provided for @desktop_quickJumpFull.
  ///
  /// In en, this message translates to:
  /// **'Jump to any report or module...'**
  String get desktop_quickJumpFull;

  /// No description provided for @desktop_paletteHint.
  ///
  /// In en, this message translates to:
  /// **'Type a module, report, or action...'**
  String get desktop_paletteHint;

  /// No description provided for @desktop_noMatchingModules.
  ///
  /// In en, this message translates to:
  /// **'No matching modules'**
  String get desktop_noMatchingModules;

  /// No description provided for @desktop_catCore.
  ///
  /// In en, this message translates to:
  /// **'Core'**
  String get desktop_catCore;

  /// No description provided for @desktop_catReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get desktop_catReports;

  /// No description provided for @desktop_catFilter.
  ///
  /// In en, this message translates to:
  /// **'Filter'**
  String get desktop_catFilter;

  /// No description provided for @desktop_catTools.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get desktop_catTools;

  /// No description provided for @desktop_catSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get desktop_catSystem;

  /// No description provided for @desktop_refreshStats.
  ///
  /// In en, this message translates to:
  /// **'Refresh Stats'**
  String get desktop_refreshStats;

  /// No description provided for @desktop_boothAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Booth Analytics'**
  String get desktop_boothAnalytics;

  /// No description provided for @desktop_viewBadge.
  ///
  /// In en, this message translates to:
  /// **'VIEW'**
  String get desktop_viewBadge;

  /// No description provided for @desktop_demographics.
  ///
  /// In en, this message translates to:
  /// **'Demographics'**
  String get desktop_demographics;

  /// No description provided for @desktop_chartsBadge.
  ///
  /// In en, this message translates to:
  /// **'CHARTS'**
  String get desktop_chartsBadge;

  /// No description provided for @desktop_reportsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Reports'**
  String desktop_reportsCount(String count);

  /// No description provided for @desktop_selectVoterTitle.
  ///
  /// In en, this message translates to:
  /// **'Select a Voter'**
  String get desktop_selectVoterTitle;

  /// No description provided for @desktop_selectVoterSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Click any voter from the list on the left to view full details.'**
  String get desktop_selectVoterSubtitle;

  /// No description provided for @desktop_electoralDetails.
  ///
  /// In en, this message translates to:
  /// **'Electoral Details'**
  String get desktop_electoralDetails;

  /// No description provided for @desktop_loginTagline.
  ///
  /// In en, this message translates to:
  /// **'Official Electoral & Booth Management Desktop Portal'**
  String get desktop_loginTagline;

  /// No description provided for @desktop_featLookupTitle.
  ///
  /// In en, this message translates to:
  /// **'Instant Voter Lookup'**
  String get desktop_featLookupTitle;

  /// No description provided for @desktop_featLookupDesc.
  ///
  /// In en, this message translates to:
  /// **'Search across voter rolls, part numbers, and booths.'**
  String get desktop_featLookupDesc;

  /// No description provided for @desktop_featAnalyticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Demographic & Booth Analytics'**
  String get desktop_featAnalyticsTitle;

  /// No description provided for @desktop_featAnalyticsDesc.
  ///
  /// In en, this message translates to:
  /// **'Visual age, gender, caste, and address breakdowns.'**
  String get desktop_featAnalyticsDesc;

  /// No description provided for @desktop_featSyncTitle.
  ///
  /// In en, this message translates to:
  /// **'Unified Mobile & Desktop Sync'**
  String get desktop_featSyncTitle;

  /// No description provided for @desktop_featSyncDesc.
  ///
  /// In en, this message translates to:
  /// **'One directory codebase synced seamlessly with Supabase.'**
  String get desktop_featSyncDesc;

  /// No description provided for @desktop_loginFooter.
  ///
  /// In en, this message translates to:
  /// **'Version {version} • Krishna Consultant, Pune'**
  String desktop_loginFooter(String version);

  /// No description provided for @settings_toolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Support, Alerts & Tools'**
  String get settings_toolsTitle;

  /// No description provided for @settings_notificationsDesc.
  ///
  /// In en, this message translates to:
  /// **'View recent voter & survey alerts'**
  String get settings_notificationsDesc;

  /// No description provided for @settings_scannerDesc.
  ///
  /// In en, this message translates to:
  /// **'Scan Voter ID or QR codes'**
  String get settings_scannerDesc;

  /// No description provided for @scanner_desktopNote.
  ///
  /// In en, this message translates to:
  /// **'Live camera barcode scanning is available on mobile devices. On desktop, you can select an image file or search voters directly by EPIC ID.'**
  String get scanner_desktopNote;

  /// No description provided for @scanner_selectImage.
  ///
  /// In en, this message translates to:
  /// **'Select Image'**
  String get scanner_selectImage;

  /// No description provided for @scanner_searchById.
  ///
  /// In en, this message translates to:
  /// **'Search by ID'**
  String get scanner_searchById;

  /// No description provided for @group_allPartBooths.
  ///
  /// In en, this message translates to:
  /// **'All Part / Booth Numbers ({count})'**
  String group_allPartBooths(String count);

  /// No description provided for @group_partBoothItem.
  ///
  /// In en, this message translates to:
  /// **'Part / Booth {ac}'**
  String group_partBoothItem(String ac);

  /// No description provided for @duplicate_clustersTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} Duplicate Clusters'**
  String duplicate_clustersTitle(String count);

  /// No description provided for @special_votersTitle.
  ///
  /// In en, this message translates to:
  /// **'{count} Special Voters'**
  String special_votersTitle(String count);

  /// No description provided for @survey_backToSurveys.
  ///
  /// In en, this message translates to:
  /// **'Back to Surveys'**
  String get survey_backToSurveys;

  /// No description provided for @survey_createFormTitle.
  ///
  /// In en, this message translates to:
  /// **'New Non-Voter Survey Form'**
  String get survey_createFormTitle;

  /// No description provided for @survey_newSurveyBtn.
  ///
  /// In en, this message translates to:
  /// **'New Survey'**
  String get survey_newSurveyBtn;

  /// No description provided for @survey_profession.
  ///
  /// In en, this message translates to:
  /// **'Profession'**
  String get survey_profession;

  /// No description provided for @familyWise_moduleTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Wise Module'**
  String get familyWise_moduleTitle;

  /// No description provided for @familyWise_comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Household grouping and family analytics are coming in the next update.'**
  String get familyWise_comingSoon;

  /// No description provided for @familySlip_generatorTitle.
  ///
  /// In en, this message translates to:
  /// **'Family Slip Generator'**
  String get familySlip_generatorTitle;

  /// No description provided for @familySlip_comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Printable family polling slips are coming in the next update.'**
  String get familySlip_comingSoon;

  /// No description provided for @familySlip_subtitleShort.
  ///
  /// In en, this message translates to:
  /// **'Printable household polling slips'**
  String get familySlip_subtitleShort;

  /// No description provided for @familyVoting_comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Household voting status tracking is coming in the next update.'**
  String get familyVoting_comingSoon;

  /// No description provided for @familyVoting_subtitleShort.
  ///
  /// In en, this message translates to:
  /// **'Household voting status & outreach tracking'**
  String get familyVoting_subtitleShort;

  /// No description provided for @familyMemberSlip_comingSoon.
  ///
  /// In en, this message translates to:
  /// **'Member-level polling slip generation is coming in the next update.'**
  String get familyMemberSlip_comingSoon;

  /// No description provided for @familyMemberSlip_subtitleShort.
  ///
  /// In en, this message translates to:
  /// **'Individual slips grouped by household'**
  String get familyMemberSlip_subtitleShort;

  /// No description provided for @search_ageFrom.
  ///
  /// In en, this message translates to:
  /// **'Age From'**
  String get search_ageFrom;

  /// No description provided for @search_ageTo.
  ///
  /// In en, this message translates to:
  /// **'Age To'**
  String get search_ageTo;

  /// No description provided for @search_allGenders.
  ///
  /// In en, this message translates to:
  /// **'All Genders'**
  String get search_allGenders;

  /// No description provided for @common_apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get common_apply;

  /// No description provided for @voter_relation.
  ///
  /// In en, this message translates to:
  /// **'Relation'**
  String get voter_relation;

  /// No description provided for @voter_relationType.
  ///
  /// In en, this message translates to:
  /// **'Relation Type'**
  String get voter_relationType;

  /// No description provided for @voter_relFather.
  ///
  /// In en, this message translates to:
  /// **'Father'**
  String get voter_relFather;

  /// No description provided for @voter_relHusband.
  ///
  /// In en, this message translates to:
  /// **'Husband'**
  String get voter_relHusband;

  /// No description provided for @voter_relMother.
  ///
  /// In en, this message translates to:
  /// **'Mother'**
  String get voter_relMother;

  /// No description provided for @voter_relWife.
  ///
  /// In en, this message translates to:
  /// **'Wife'**
  String get voter_relWife;

  /// No description provided for @voter_relOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get voter_relOther;

  /// No description provided for @voter_relGuardian.
  ///
  /// In en, this message translates to:
  /// **'Guardian'**
  String get voter_relGuardian;

  /// No description provided for @voter_familyMembers.
  ///
  /// In en, this message translates to:
  /// **'Family Members'**
  String get voter_familyMembers;

  /// No description provided for @voter_noFamilyMembers.
  ///
  /// In en, this message translates to:
  /// **'No other family members found in this booth/household.'**
  String get voter_noFamilyMembers;

  /// No description provided for @voter_relSon.
  ///
  /// In en, this message translates to:
  /// **'Son'**
  String get voter_relSon;

  /// No description provided for @voter_relDaughter.
  ///
  /// In en, this message translates to:
  /// **'Daughter'**
  String get voter_relDaughter;

  /// No description provided for @voter_relBrother.
  ///
  /// In en, this message translates to:
  /// **'Brother'**
  String get voter_relBrother;

  /// No description provided for @voter_relSister.
  ///
  /// In en, this message translates to:
  /// **'Sister'**
  String get voter_relSister;

  /// No description provided for @voter_relHead.
  ///
  /// In en, this message translates to:
  /// **'Head'**
  String get voter_relHead;

  /// No description provided for @voter_relDaughterInLaw.
  ///
  /// In en, this message translates to:
  /// **'Daughter-in-Law'**
  String get voter_relDaughterInLaw;

  /// No description provided for @voter_relGrandson.
  ///
  /// In en, this message translates to:
  /// **'Grandson'**
  String get voter_relGrandson;

  /// No description provided for @voter_relGranddaughter.
  ///
  /// In en, this message translates to:
  /// **'Granddaughter'**
  String get voter_relGranddaughter;

  /// No description provided for @voter_relGranddaughterInLaw.
  ///
  /// In en, this message translates to:
  /// **'Grandson\'s Wife'**
  String get voter_relGranddaughterInLaw;

  /// No description provided for @voter_relSisterInLaw.
  ///
  /// In en, this message translates to:
  /// **'Sister-in-Law'**
  String get voter_relSisterInLaw;

  /// No description provided for @voter_relNephew.
  ///
  /// In en, this message translates to:
  /// **'Nephew'**
  String get voter_relNephew;

  /// No description provided for @voter_relNiece.
  ///
  /// In en, this message translates to:
  /// **'Niece'**
  String get voter_relNiece;

  /// No description provided for @voter_relGreatGrandson.
  ///
  /// In en, this message translates to:
  /// **'Great-Grandson'**
  String get voter_relGreatGrandson;

  /// No description provided for @voter_relGreatGranddaughter.
  ///
  /// In en, this message translates to:
  /// **'Great-Granddaughter'**
  String get voter_relGreatGranddaughter;

  /// No description provided for @voter_relRelative.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get voter_relRelative;

  /// No description provided for @voter_acNo.
  ///
  /// In en, this message translates to:
  /// **'AC No.'**
  String get voter_acNo;

  /// No description provided for @voter_birthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get voter_birthday;

  /// No description provided for @voter_campaignSurveyTitle.
  ///
  /// In en, this message translates to:
  /// **'Survey & Campaign Status'**
  String get voter_campaignSurveyTitle;

  /// No description provided for @voter_votingStatus.
  ///
  /// In en, this message translates to:
  /// **'Voting Status'**
  String get voter_votingStatus;

  /// No description provided for @voter_visitedBy.
  ///
  /// In en, this message translates to:
  /// **'Visited By / Worker'**
  String get voter_visitedBy;

  /// No description provided for @voter_favourStatus.
  ///
  /// In en, this message translates to:
  /// **'Favour Status'**
  String get voter_favourStatus;

  /// No description provided for @voter_surveyStatus.
  ///
  /// In en, this message translates to:
  /// **'Survey Status'**
  String get voter_surveyStatus;

  /// No description provided for @voter_roleTag.
  ///
  /// In en, this message translates to:
  /// **'Role / Wing Tag'**
  String get voter_roleTag;

  /// No description provided for @voter_specialVoter.
  ///
  /// In en, this message translates to:
  /// **'Special Voter'**
  String get voter_specialVoter;

  /// No description provided for @voter_deceased.
  ///
  /// In en, this message translates to:
  /// **'Deceased'**
  String get voter_deceased;

  /// No description provided for @voter_yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get voter_yes;

  /// No description provided for @voter_visited.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get voter_visited;

  /// No description provided for @voter_notVisited.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get voter_notVisited;

  /// No description provided for @voter_editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit Details'**
  String get voter_editDetails;

  /// No description provided for @voter_updateDetails.
  ///
  /// In en, this message translates to:
  /// **'Update Details'**
  String get voter_updateDetails;

  /// No description provided for @voter_editExistingTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit Existing Details'**
  String get voter_editExistingTitle;

  /// No description provided for @voter_editExistingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Modify information currently available on this voter profile.'**
  String get voter_editExistingSubtitle;

  /// No description provided for @voter_updateMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Missing Details'**
  String get voter_updateMissingTitle;

  /// No description provided for @voter_updateMissingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Fill in information that is not yet available on this voter profile.'**
  String get voter_updateMissingSubtitle;

  /// No description provided for @voter_noExistingEditable.
  ///
  /// In en, this message translates to:
  /// **'No existing editable fields found. Use Update Details to add information.'**
  String get voter_noExistingEditable;

  /// No description provided for @voter_allFieldsFilled.
  ///
  /// In en, this message translates to:
  /// **'All fields are already filled. Use Edit Details to modify them.'**
  String get voter_allFieldsFilled;

  /// No description provided for @voter_fullNameLocal.
  ///
  /// In en, this message translates to:
  /// **'Full Name (Regional)'**
  String get voter_fullNameLocal;

  /// No description provided for @voter_fullNameEng.
  ///
  /// In en, this message translates to:
  /// **'Full Name (English)'**
  String get voter_fullNameEng;

  /// No description provided for @voter_relationLocal.
  ///
  /// In en, this message translates to:
  /// **'Relation Name (Regional)'**
  String get voter_relationLocal;

  /// No description provided for @voter_relationEng.
  ///
  /// In en, this message translates to:
  /// **'Relation Name (English)'**
  String get voter_relationEng;

  /// No description provided for @voter_saveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save Changes'**
  String get voter_saveChanges;

  /// No description provided for @voter_saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get voter_saving;

  /// No description provided for @voter_detailsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Voter details updated'**
  String get voter_detailsUpdated;

  /// No description provided for @team_title.
  ///
  /// In en, this message translates to:
  /// **'My Team'**
  String get team_title;

  /// No description provided for @team_subtitle.
  ///
  /// In en, this message translates to:
  /// **'Manage team IDs & feature access'**
  String get team_subtitle;

  /// No description provided for @team_addMember.
  ///
  /// In en, this message translates to:
  /// **'Add Member'**
  String get team_addMember;

  /// No description provided for @team_editMember.
  ///
  /// In en, this message translates to:
  /// **'Edit Member'**
  String get team_editMember;

  /// No description provided for @team_deleteMember.
  ///
  /// In en, this message translates to:
  /// **'Remove Member'**
  String get team_deleteMember;

  /// No description provided for @team_deleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from this workspace?'**
  String team_deleteConfirm(String name);

  /// No description provided for @team_loginId.
  ///
  /// In en, this message translates to:
  /// **'Login ID'**
  String get team_loginId;

  /// No description provided for @team_loginIdHint.
  ///
  /// In en, this message translates to:
  /// **'e.g. booth_01 or email'**
  String get team_loginIdHint;

  /// No description provided for @team_password.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get team_password;

  /// No description provided for @team_newPasswordHint.
  ///
  /// In en, this message translates to:
  /// **'Blank to keep current'**
  String get team_newPasswordHint;

  /// No description provided for @team_role.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get team_role;

  /// No description provided for @team_status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get team_status;

  /// No description provided for @team_active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get team_active;

  /// No description provided for @team_suspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get team_suspended;

  /// No description provided for @team_fullAccess.
  ///
  /// In en, this message translates to:
  /// **'Full Access'**
  String get team_fullAccess;

  /// No description provided for @team_selectedFeatures.
  ///
  /// In en, this message translates to:
  /// **'{count} features'**
  String team_selectedFeatures(String count);

  /// No description provided for @team_selectAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get team_selectAll;

  /// No description provided for @team_clearAll.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get team_clearAll;

  /// No description provided for @team_noMembers.
  ///
  /// In en, this message translates to:
  /// **'No Team Members'**
  String get team_noMembers;

  /// No description provided for @team_noMembersSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a member ID and select features.'**
  String get team_noMembersSubtitle;

  /// No description provided for @team_credentialsReady.
  ///
  /// In en, this message translates to:
  /// **'Account Created'**
  String get team_credentialsReady;

  /// No description provided for @team_featurePermissions.
  ///
  /// In en, this message translates to:
  /// **'Feature Access'**
  String get team_featurePermissions;

  /// No description provided for @special_listTitle.
  ///
  /// In en, this message translates to:
  /// **'Special Voters List'**
  String get special_listTitle;

  /// No description provided for @special_addVoter.
  ///
  /// In en, this message translates to:
  /// **'Add Voter'**
  String get special_addVoter;

  /// No description provided for @special_selectVoterTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Special Voter'**
  String get special_selectVoterTitle;

  /// No description provided for @special_addBtn.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get special_addBtn;

  /// No description provided for @special_addedSuccess.
  ///
  /// In en, this message translates to:
  /// **'Voter added to special list'**
  String get special_addedSuccess;

  /// No description provided for @special_completed.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get special_completed;

  /// No description provided for @special_allStatus.
  ///
  /// In en, this message translates to:
  /// **'All Status'**
  String get special_allStatus;

  /// No description provided for @special_addToSpecial.
  ///
  /// In en, this message translates to:
  /// **'Add to Special Voters'**
  String get special_addToSpecial;

  /// No description provided for @special_selectLoaded.
  ///
  /// In en, this message translates to:
  /// **'Select Loaded'**
  String get special_selectLoaded;

  /// No description provided for @special_addSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'Add Selected ({count})'**
  String special_addSelectedCount(String count);

  /// No description provided for @special_addedMultipleSuccess.
  ///
  /// In en, this message translates to:
  /// **'{count} voters added to special list'**
  String special_addedMultipleSuccess(String count);

  /// No description provided for @voter_addToSpecial.
  ///
  /// In en, this message translates to:
  /// **'Add Special'**
  String get voter_addToSpecial;

  /// No description provided for @voter_removeFromSpecial.
  ///
  /// In en, this message translates to:
  /// **'Special Voter'**
  String get voter_removeFromSpecial;

  /// No description provided for @offline_title.
  ///
  /// In en, this message translates to:
  /// **'Offline Local Database'**
  String get offline_title;

  /// No description provided for @offline_downloadDesc.
  ///
  /// In en, this message translates to:
  /// **'Download voters once to run search & lists locally in milliseconds. Only edits sync with server.'**
  String get offline_downloadDesc;

  /// No description provided for @offline_downloadBtn.
  ///
  /// In en, this message translates to:
  /// **'Download Offline Data'**
  String get offline_downloadBtn;

  /// No description provided for @offline_redownloadBtn.
  ///
  /// In en, this message translates to:
  /// **'Re-download All Data'**
  String get offline_redownloadBtn;

  /// No description provided for @offline_downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading {done} / {total} voters...'**
  String offline_downloading(String done, String total);

  /// No description provided for @offline_ready.
  ///
  /// In en, this message translates to:
  /// **'Offline Ready ({count} voters)'**
  String offline_ready(String count);

  /// No description provided for @offline_syncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync Updates'**
  String get offline_syncNow;

  /// No description provided for @offline_deleteBtn.
  ///
  /// In en, this message translates to:
  /// **'Delete Offline Data'**
  String get offline_deleteBtn;

  /// No description provided for @offline_pendingEdits.
  ///
  /// In en, this message translates to:
  /// **'{count} pending server edits'**
  String offline_pendingEdits(String count);

  /// No description provided for @offline_syncSuccess.
  ///
  /// In en, this message translates to:
  /// **'Synced: {pushed} uploaded, {pulled} updated'**
  String offline_syncSuccess(String pushed, String pulled);

  /// No description provided for @offline_setupTitle.
  ///
  /// In en, this message translates to:
  /// **'Download Tenant Voter Data'**
  String get offline_setupTitle;

  /// No description provided for @offline_setupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your device is in 0-state. Download this constituency\'s voter database once to run all searches, lists, and reports locally. Only edits sync with the server.'**
  String get offline_setupSubtitle;

  /// No description provided for @offline_zeroStateBadge.
  ///
  /// In en, this message translates to:
  /// **'0 Voters Loaded · Setup Required'**
  String get offline_zeroStateBadge;

  /// No description provided for @offline_checkingLocal.
  ///
  /// In en, this message translates to:
  /// **'Checking local constituency database...'**
  String get offline_checkingLocal;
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
