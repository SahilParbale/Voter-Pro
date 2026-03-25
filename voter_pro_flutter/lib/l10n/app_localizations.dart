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
