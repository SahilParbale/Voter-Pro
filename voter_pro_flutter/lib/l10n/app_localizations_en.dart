// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Votors Pro';

  @override
  String get login_welcome => 'Welcome Back';

  @override
  String get login_subtitle => 'Sign in to continue to Votors Pro';

  @override
  String get login_portalSubtitle => 'Official Administrative Portal';

  @override
  String get login_authorizedOnly => 'Authorized Access Only';

  @override
  String get login_fullName => 'Full Name';

  @override
  String get login_fullNamePlaceholder => 'Enter your full name';

  @override
  String get login_nameRequired => 'Name is required';

  @override
  String get login_mobile => 'Mobile Number';

  @override
  String get login_mobilePlaceholder => 'Enter mobile number';

  @override
  String get login_mobileRequired => 'Mobile number is required';

  @override
  String get login_email => 'Email (optional)';

  @override
  String get login_emailPlaceholder => 'Enter email address';

  @override
  String get login_activationKey => 'Activation Key';

  @override
  String get login_activationKeyPlaceholder => 'Enter activation key';

  @override
  String get login_keyRequired => 'Security key is required';

  @override
  String get login_submit => 'Sign In';

  @override
  String get login_authenticate => 'Authenticate';

  @override
  String get login_loading => 'Signing in...';

  @override
  String get login_error => 'Login Failed';

  @override
  String get login_invalidKey =>
      'Invalid Activation Key. Please enter the correct key.';

  @override
  String login_copyright(String year) {
    return '© $year Votors Pro Intelligence Systems';
  }

  @override
  String get nav_home => 'Home';

  @override
  String get nav_stats => 'Stats';

  @override
  String get nav_users => 'Users';

  @override
  String get dashboard_title => 'Dashboard';

  @override
  String get dashboard_search => 'Search Voters';

  @override
  String get dashboard_reports => 'Reports';

  @override
  String get dashboard_statistics => 'Statistics';

  @override
  String get dashboard_users => 'User Management';

  @override
  String get dashboard_settings => 'Settings';

  @override
  String get dashboard_survey => 'Survey';

  @override
  String get dashboard_map => 'Ward Map';

  @override
  String get dashboard_about => 'About';

  @override
  String get dashboard_query => 'Query';

  @override
  String get dashboard_boothMgt => 'Booth Management';

  @override
  String get dashboard_boothMgtDesc =>
      'Polling progress, pending & family voting';

  @override
  String get dashboard_electionMgt => 'Election Management';

  @override
  String get dashboard_electionMgtDesc =>
      'Allocations, favour, problems & outreach';

  @override
  String get dashboard_logout => 'Logout';

  @override
  String dashboard_bannerNotFound(String number) {
    return 'Banner $number not found';
  }

  @override
  String get search_title => 'Search Voters';

  @override
  String get search_placeholder => 'Search by name, voter ID...';

  @override
  String get search_noResults => 'No voters found';

  @override
  String get search_loading => 'Searching...';

  @override
  String search_showingRecords(String count) {
    return 'SHOWING $count RECORDS';
  }

  @override
  String get reports_title => 'Reports';

  @override
  String get reports_subtitle => 'Generate powerful insights and analytics.';

  @override
  String get reports_searchPlaceholder => 'Search reports...';

  @override
  String get reports_noReportsFound => 'No reports found.';

  @override
  String get reports_addressWise => 'Address Wise';

  @override
  String get reports_casteWise => 'Caste Wise';

  @override
  String get reports_familyWise => 'Family Wise Slip';

  @override
  String get reports_lastNameWise => 'Last Name Wise';

  @override
  String get reports_houseNumberWise => 'House Number Wise';

  @override
  String get reports_nagarWise => 'Nagar Wise';

  @override
  String get reports_societyWise => 'Society Wise';

  @override
  String get reports_educationWise => 'Education Wise';

  @override
  String get reports_professionWise => 'Profession Wise';

  @override
  String get reports_familySlip => 'Family Slip';

  @override
  String get reports_familyVoting => 'Family Voting List';

  @override
  String get reports_familyMemberSlip => 'Family Member Slip';

  @override
  String get reports_duplicate => 'Duplicate Voters';

  @override
  String get reports_special => 'Special Voters';

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_theme => 'Theme';

  @override
  String get settings_about => 'About App';

  @override
  String get settings_logout => 'Logout';

  @override
  String get common_back => 'Back';

  @override
  String get common_save => 'Save';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_delete => 'Delete';

  @override
  String get common_edit => 'Edit';

  @override
  String get common_close => 'Close';

  @override
  String get common_ok => 'OK';

  @override
  String get common_done => 'Done';

  @override
  String get common_select => 'Select';

  @override
  String get common_others => 'Others';

  @override
  String get common_requiredField => 'This field is required';

  @override
  String get common_comingSoonInProgress =>
      'Coming soon — implementation in progress';

  @override
  String common_errorWithDetails(String error) {
    return 'Error: $error';
  }

  @override
  String get common_loading => 'Loading...';

  @override
  String get common_error => 'An error occurred';

  @override
  String get common_retry => 'Retry';

  @override
  String get common_noData => 'No data available';

  @override
  String get common_export => 'Export';

  @override
  String get common_search => 'Search';

  @override
  String get common_filter => 'Filter';

  @override
  String get common_total => 'Total';

  @override
  String get gender_male => 'Male';

  @override
  String get gender_female => 'Female';

  @override
  String get gender_other => 'Other';

  @override
  String get voter_id => 'Voter ID';

  @override
  String get voter_name => 'Name';

  @override
  String get voter_age => 'Age';

  @override
  String voter_ageYears(String age) {
    return '$age YRS';
  }

  @override
  String voter_partChip(String partNo) {
    return 'PART $partNo';
  }

  @override
  String get voter_personalInfo => 'Personal Information';

  @override
  String get voter_detailsTitle => 'Voter Details';

  @override
  String get voter_gender => 'Gender';

  @override
  String get voter_address => 'Address';

  @override
  String get voter_mobile => 'Mobile';

  @override
  String get voter_caste => 'Caste';

  @override
  String get voter_education => 'Education';

  @override
  String get voter_profession => 'Profession';

  @override
  String get voter_partNo => 'Part No';

  @override
  String get voter_sectionNo => 'Section No';

  @override
  String get voter_boothAddress => 'Booth Address';

  @override
  String get voter_houseNumber => 'House Number';

  @override
  String get voter_nagar => 'Nagar';

  @override
  String get voter_society => 'Society';

  @override
  String get language_english => 'English';

  @override
  String get language_hindi => 'हिंदी';

  @override
  String get language_marathi => 'मराठी';

  @override
  String get language_tamil => 'தமிழ்';

  @override
  String get reports_nameWise => 'Name Wise';

  @override
  String get reports_alphabetical => 'Alphabetical';

  @override
  String get reports_boothWise => 'Booth Wise';

  @override
  String get reports_ageWise => 'Age Wise';

  @override
  String get reports_mobileWise => 'Mobile Number Wise';

  @override
  String get reports_favourWise => 'Favour Wise';

  @override
  String get reports_deadVoters => 'Dead Voters';

  @override
  String get reports_birthday => 'Birthday';

  @override
  String get reports_nonVoters => 'Non Voters';

  @override
  String get reports_visited => 'Visited';

  @override
  String get reports_partyWorker => 'Party Worker';

  @override
  String get greeting_morning => 'Good Morning,';

  @override
  String get greeting_afternoon => 'Good Afternoon,';

  @override
  String get greeting_evening => 'Good Evening,';

  @override
  String get dashboard_totalVoters => 'Total Voters';

  @override
  String get dashboard_votedToday => 'Voted Today';

  @override
  String get dashboard_adminActions => 'Administrative Actions';

  @override
  String get dashboard_adminActionsDesc => 'Manage your voter data efficiently';

  @override
  String get dashboard_reportsDesc => 'All reports';

  @override
  String get dashboard_searchDesc => 'Find by name/ID';

  @override
  String get dashboard_usersDesc => 'Manage users';

  @override
  String get dashboard_statisticsDesc => 'View stats';

  @override
  String get dashboard_surveyDesc => 'Conduct survey';

  @override
  String get dashboard_queryDesc => 'Custom queries';

  @override
  String get dashboard_aboutDesc => 'App info';

  @override
  String get dashboard_mapDesc => 'View on map';

  @override
  String get dashboard_officialUser => 'Official User';

  @override
  String get stats_exportComingSoon => 'Export functionality coming soon';

  @override
  String get stats_rpcErrorText =>
      'Error loading statistics. Please try again.';

  @override
  String get stats_totalBooths => 'Total Booths';

  @override
  String get stats_tabAge => 'Age';

  @override
  String get stats_tabGender => 'Gender';

  @override
  String get stats_tabCounters => 'Counters';

  @override
  String get stats_noAgeData => 'No age data available';

  @override
  String get stats_ageDistribution => 'Age Distribution';

  @override
  String get stats_years => 'years';

  @override
  String get stats_noGenderData => 'No gender data available';

  @override
  String get stats_genderDistribution => 'Gender Distribution';

  @override
  String get stats_comingSoonTitle => 'Coming Soon';

  @override
  String get stats_comingSoonDesc =>
      'Advanced analytics will be available in the next update.';

  @override
  String get users_error => 'Error loading users. Please try again.';

  @override
  String get users_permissionsTitle => 'User Permissions';

  @override
  String get users_unknownUser => 'Unknown User';

  @override
  String get users_availablePermissions => 'Available Permissions';

  @override
  String get users_permDashboard => 'Dashboard Access';

  @override
  String get users_permReport => 'Report Generation';

  @override
  String get users_permUserMgmt => 'User Management';

  @override
  String get users_permSurvey => 'Survey Creation';

  @override
  String get users_permExport => 'Data Export';

  @override
  String get users_permSettings => 'Settings Access';

  @override
  String get users_permissionsSaved => 'Permissions saved successfully';

  @override
  String get users_searchPlaceholder => 'Search for users...';

  @override
  String get users_noUsersFound => 'No Users Found';

  @override
  String get users_unknown => 'Unknown';

  @override
  String get users_notProvided => 'Not provided';

  @override
  String get users_statusActive => 'Active';

  @override
  String get users_email => 'Email';

  @override
  String get users_lastLogin => 'Last Login';

  @override
  String get users_btnAccess => 'Access';

  @override
  String get users_btnActivity => 'Activity';

  @override
  String get settings_savedSuccessfully => 'Settings saved successfully';

  @override
  String get settings_tabGeneral => 'GENERAL';

  @override
  String get settings_tabNotifications => 'NOTIFICATIONS';

  @override
  String get settings_tabSecurity => 'SECURITY';

  @override
  String get settings_tabData => 'DATA';

  @override
  String get settings_generalTitle => 'General Settings';

  @override
  String get settings_appNameField => 'App Name';

  @override
  String get settings_appNameValue => 'Voter Management System';

  @override
  String get settings_orgField => 'Organization';

  @override
  String get settings_orgValue => 'Political Party Organization';

  @override
  String get settings_themeLight => 'Light Theme';

  @override
  String get settings_themeDark => 'Dark Theme';

  @override
  String get settings_themeSystem => 'System Default';

  @override
  String get settings_notifTitle => 'Notifications';

  @override
  String get settings_notifPush => 'Push Notifications';

  @override
  String get settings_notifPushDesc => 'Receive push alerts on device';

  @override
  String get settings_notifEmail => 'Email Notifications';

  @override
  String get settings_notifEmailDesc => 'Receive daily and weekly summaries';

  @override
  String get settings_notifSms => 'SMS Notifications';

  @override
  String get settings_notifSmsDesc => 'Receive critical alerts via SMS';

  @override
  String get settings_notifSurvey => 'Survey Reminders';

  @override
  String get settings_notifSurveyDesc => 'Get notified about pending surveys';

  @override
  String get settings_securityTitle => 'Security';

  @override
  String get settings_secAutoLogout => 'Auto Logout';

  @override
  String get settings_secAutoLogoutDesc =>
      'Automatically logout after inactivity';

  @override
  String get settings_secLogoutTime => 'Auto Logout Time';

  @override
  String get settings_time15m => '15 Minutes';

  @override
  String get settings_time30m => '30 Minutes';

  @override
  String get settings_time1h => '1 Hour';

  @override
  String get settings_time2h => '2 Hours';

  @override
  String get settings_sec2FA => 'Two-Factor Authentication';

  @override
  String get settings_sec2FADesc => 'Require OTP for login';

  @override
  String get settings_secBiometric => 'Biometric Authentication';

  @override
  String get settings_secBiometricDesc => 'Use fingerprint/face ID';

  @override
  String get settings_dataTitle => 'Data & Backup';

  @override
  String get settings_dataAutoBackup => 'Auto Backup';

  @override
  String get settings_dataAutoBackupDesc =>
      'Automatically backup data to cloud';

  @override
  String get settings_dataBackupFreq => 'Backup Frequency';

  @override
  String get settings_freqHourly => 'Hourly';

  @override
  String get settings_freqDaily => 'Daily';

  @override
  String get settings_freqWeekly => 'Weekly';

  @override
  String get settings_freqMonthly => 'Monthly';

  @override
  String get settings_dataRetention => 'Data Retention (Days)';

  @override
  String get settings_dataExportFormat => 'Default Export Format';

  @override
  String get settings_formatExcel => 'Excel (.xlsx)';

  @override
  String get settings_formatCsv => 'CSV';

  @override
  String get settings_formatPdf => 'PDF';

  @override
  String get settings_formatJson => 'JSON';

  @override
  String get settings_dataSyncing => 'Syncing data with cloud...';

  @override
  String get settings_dataSyncBtn => 'Sync with Cloud';

  @override
  String get notification_title => 'Notifications';

  @override
  String get notification_markAsRead => 'Mark all as read';

  @override
  String get notification_markAsReadSuccess =>
      'All notifications marked as read';

  @override
  String get notification_noNotifications => 'No notifications yet';

  @override
  String get notification_type_info => 'Info';

  @override
  String get notification_type_success => 'Success';

  @override
  String get notification_type_warning => 'Warning';

  @override
  String get notification_type_event => 'Event';

  @override
  String get notification_ago_m => 'm ago';

  @override
  String get notification_ago_h => 'h ago';

  @override
  String get notification_ago_d => 'd ago';

  @override
  String get notification_item1Title => 'New Voter Added';

  @override
  String notification_item1Msg(String ward) {
    return 'A new voter has been registered in Ward $ward.';
  }

  @override
  String get notification_item2Title => 'Survey Completed';

  @override
  String notification_item2Msg(String booth) {
    return 'The booth-level survey for Booth $booth is now complete.';
  }

  @override
  String get notification_item3Title => 'System Update';

  @override
  String notification_item3Msg(String version) {
    return 'Application version $version is now available for download.';
  }

  @override
  String get notification_item4Title => 'Meeting Reminder';

  @override
  String notification_item4Msg(String time) {
    return 'Party worker meeting scheduled for tomorrow at $time.';
  }

  @override
  String get notification_time10Am => '10 AM';

  @override
  String get about_companyName => 'CodeCraft Solutions';

  @override
  String about_experienceBadge(String years) {
    return '$years+ Years Experience';
  }

  @override
  String about_description(String years, String candidates) {
    return 'At CodeCraft Solutions, we build scalable web, mobile, AI, and enterprise software tailored to solve real problems and drive business growth.\n\nWith $years+ years of engineering craft, our 6-step delivery approach spans Discover → Plan → Design → Develop → Deploy → Support.\n\nCore Values: Simplicity • Quality • Collaboration • Ownership • Impact';
  }

  @override
  String get about_softwareTitle => 'Products & Solutions';

  @override
  String get about_softwareIntro =>
      'CodeCraft Solutions designs and delivers scalable proprietary products for civic, election, AI, and enterprise operations:';

  @override
  String get about_software1 =>
      'Krishnaniti — Political Management Platform (Web / Cloud)';

  @override
  String get about_software2 =>
      'Voter Connect Pro — Election Management App (Android / iOS)';

  @override
  String get about_software3 =>
      'BuildVision AI — 3D / AR / VR Construction Tech';

  @override
  String get about_software4 => 'LedgerOS — Cloud Business Management & ERP';

  @override
  String get about_servicesTitle => 'Our Services';

  @override
  String get about_servicesDesc =>
      'From Software Engineering, System Architecture & UI/UX Design to Custom Web & Mobile Apps, AI & Automation Solutions, and Cloud Deployment & 24/7 Support — we deliver end-to-end digital innovation under one roof.';

  @override
  String get about_contactUs => 'Contact Us';

  @override
  String get about_office => 'Pune Headquarters';

  @override
  String get about_officeAddress =>
      'Vinayak, Flat No. 1/13, Ground Floor, Prabhat Road Lane No. 10, Near Sanjeevan Ayurved, Deccan, Pune 411004, Maharashtra';

  @override
  String about_copyright(String year) {
    return '© $year CodeCraft Solutions. All rights reserved.';
  }

  @override
  String get query_userNotSynced => 'User not synced to database yet.';

  @override
  String query_errorFetching(String error) {
    return 'Error fetching queries: $error';
  }

  @override
  String get query_fillRequired => 'Please fill all required fields';

  @override
  String get query_submitSuccess => 'Query submitted successfully!';

  @override
  String query_errorSubmitting(String error) {
    return 'Error submitting query: $error';
  }

  @override
  String get query_submitTab => 'Submit Query';

  @override
  String get query_myQueriesTab => 'My Queries';

  @override
  String get query_submitNewTitle => 'Submit New Query';

  @override
  String get query_titleLabel => 'Query Title';

  @override
  String get query_titleHint => 'Brief title for your query';

  @override
  String get query_categoryLabel => 'Category';

  @override
  String get query_priorityLabel => 'Priority';

  @override
  String get query_descriptionLabel => 'Detailed Description';

  @override
  String get query_descriptionHint => 'Please describe your query in detail...';

  @override
  String get query_submitting => 'Submitting...';

  @override
  String get query_noQueriesFound => 'No Queries Found';

  @override
  String get query_noQueriesDesc => 'You have not submitted any queries yet.';

  @override
  String get query_submitFirst => 'Submit First Query';

  @override
  String get query_noTitle => 'No Title';

  @override
  String get query_generalCategory => 'General';

  @override
  String get query_officialResponse => 'Official Response';

  @override
  String get query_catBug => 'Bug';

  @override
  String get query_catFeature => 'Feature';

  @override
  String get query_catEnhancement => 'Enhancement';

  @override
  String get query_catSupport => 'Support';

  @override
  String get query_prioLow => 'Low';

  @override
  String get query_prioMedium => 'Medium';

  @override
  String get query_prioHigh => 'High';

  @override
  String get query_prioCritical => 'Critical';

  @override
  String get query_statusUnderReview => 'Under Review';

  @override
  String get query_statusInProgress => 'In Progress';

  @override
  String get query_statusCompleted => 'Completed';

  @override
  String get survey_submitSuccess => 'Survey submitted successfully!';

  @override
  String get survey_newBtn => 'New';

  @override
  String get survey_tabNonVoter => 'Non Voter';

  @override
  String get survey_tabNameWise => 'Name Wise';

  @override
  String get survey_tabSocietyWise => 'Society Wise';

  @override
  String get survey_nameWiseTitle => 'Name Wise Survey';

  @override
  String get survey_societyWiseTitle => 'Society Wise Survey';

  @override
  String get survey_noSurveys => 'No Surveys Available';

  @override
  String get survey_noSurveysDesc =>
      'Click the Add button to create a new survey';

  @override
  String get survey_createBtn => 'Create Survey';

  @override
  String get survey_recentActivity => 'Recent Survey Activity';

  @override
  String get survey_comingSoonDesc => 'This feature is coming soon.';

  @override
  String get survey_formTitle => 'Non-Voter Survey Form';

  @override
  String get survey_voterNameRequired => 'Voter Name *';

  @override
  String get survey_mobileRequired => 'Mobile Number *';

  @override
  String get survey_addressRequired => 'Complete Address *';

  @override
  String get survey_politicalPreference => 'Political Preference';

  @override
  String get survey_likelyToVote => 'Likely to Vote';

  @override
  String get survey_issuesConcerns => 'Main Issues/Concerns';

  @override
  String get survey_suggestions => 'Suggestions';

  @override
  String get survey_submitBtn => 'Submit Survey';

  @override
  String get survey_partyA => 'Party A';

  @override
  String get survey_partyB => 'Party B';

  @override
  String get survey_independent => 'Independent';

  @override
  String get survey_undecided => 'Undecided';

  @override
  String get survey_definitely => 'Definitely';

  @override
  String get survey_probably => 'Probably';

  @override
  String get survey_maybe => 'Maybe';

  @override
  String get survey_unlikely => 'Unlikely';

  @override
  String get survey_mockName1 => 'Raj Kumar Sharma';

  @override
  String get survey_mockName2 => 'Sunita Devi';

  @override
  String get survey_mockName3 => 'Amit Verma';

  @override
  String survey_hoursAgo(String count) {
    return '$count hours ago';
  }

  @override
  String survey_dayAgo(String count) {
    return '$count day ago';
  }

  @override
  String survey_daysAgo(String count) {
    return '$count days ago';
  }

  @override
  String get survey_completedVolunteer => 'Completed by Volunteer';

  @override
  String get survey_completedFieldWorker => 'Completed by Field Worker';

  @override
  String get survey_statusPending => 'Pending';

  @override
  String get survey_genericFormTitle => 'Survey Form';

  @override
  String get scanner_imageSelected => 'Image Selected';

  @override
  String scanner_galleryNote(String path) {
    return 'Selected image from: $path\n\nNote: Image processing for OCR/QR is not implemented for gallery yet.';
  }

  @override
  String get scanner_scannedData => 'Scanned Data';

  @override
  String get scanner_scanAgain => 'Scan Again';

  @override
  String get scanner_title => 'Document Scanner';

  @override
  String get scanner_placeFrame => 'Place document inside the frame';

  @override
  String get scanner_gallery => 'Gallery';

  @override
  String get scanner_flash => 'Flash';

  @override
  String map_selectedCoords(String lat, String lng) {
    return 'Selected: $lat, $lng';
  }

  @override
  String get map_directions => 'Directions';

  @override
  String map_wardTitle(String ward) {
    return 'Ward $ward Map';
  }

  @override
  String get map_tapHint => 'Tap map to view coordinates/location details.';

  @override
  String get map_traceTools => 'Trace Tools';

  @override
  String get map_startTracing => 'Start Manual Tracing';

  @override
  String map_pointsPrompt(String count) {
    return 'Click map to add points.\nPoints: $count';
  }

  @override
  String get map_stopTracing => 'Stop Tracing';

  @override
  String get map_undo => 'Undo';

  @override
  String get map_clear => 'Clear';

  @override
  String group_errorLoadingVoters(String error) {
    return 'Error loading voters: $error';
  }

  @override
  String get group_allAcNumbers => 'All AC Numbers';

  @override
  String group_acNumber(String ac) {
    return 'AC Number $ac';
  }

  @override
  String group_totalCategories(String count) {
    return 'TOTAL CATEGORIES: $count';
  }

  @override
  String group_rpcError(String error) {
    return 'Error: $error\nMake sure the RPC exists in Supabase.';
  }

  @override
  String get group_searchAddress => 'Search Address...';

  @override
  String get group_searchBooth => 'Search Booth...';

  @override
  String get group_searchCaste => 'Search Caste...';

  @override
  String get group_searchEducation => 'Search Education...';

  @override
  String get group_searchHouseNumber => 'Search House Number...';

  @override
  String get group_searchLastName => 'Search Last Name...';

  @override
  String get group_searchNagar => 'Search Nagar...';

  @override
  String get group_searchProfession => 'Search Profession...';

  @override
  String get group_searchSociety => 'Search Society...';

  @override
  String get duplicate_noFound => 'No duplicate voters found';

  @override
  String duplicate_relation(String relation) {
    return 'Relation: $relation';
  }

  @override
  String duplicate_serialPart(String serial, String partNo) {
    return 'Serial: $serial | Part: $partNo';
  }

  @override
  String get special_removedSuccess => 'Removed successfully';

  @override
  String special_errorRemoving(String error) {
    return 'Error removing: $error';
  }

  @override
  String get special_noFound => 'No special voters found';

  @override
  String get special_voted => 'Voted';

  @override
  String get special_pending => 'Pending';

  @override
  String get special_removeTooltip => 'Remove Special Status';

  @override
  String special_serial(String serial) {
    return 'Serial: $serial';
  }

  @override
  String special_part(String partNo) {
    return 'Part: $partNo';
  }

  @override
  String special_age(String age) {
    return 'Age: $age';
  }

  @override
  String special_gender(String gender) {
    return 'Gender: $gender';
  }

  @override
  String special_voting(String status) {
    return 'Voting: $status';
  }

  @override
  String get about_brandShort => 'CodeCraft Solutions';

  @override
  String get about_overview => 'Overview';

  @override
  String about_phoneCopied(String phone) {
    return 'Copied $phone';
  }

  @override
  String dashboard_bannerFallback(String number) {
    return 'Banner $number';
  }

  @override
  String get dashboard_liveBadge => 'LIVE';

  @override
  String dashboard_logoutConfirm(String appName) {
    return 'Are you sure you want to log out of $appName?';
  }

  @override
  String dashboard_modulesCount(String count) {
    return '$count modules';
  }

  @override
  String get duplicate_allUnique =>
      'All voter records in the active directory appear unique.';

  @override
  String duplicate_clustersIdentified(String count) {
    return '$count potential duplicate clusters identified';
  }

  @override
  String duplicate_entriesCount(String count) {
    return '$count entries';
  }

  @override
  String get duplicate_scanning => 'Scanning voter directory...';

  @override
  String get duplicate_unableToFetch => 'Unable to fetch duplicate list';

  @override
  String get familyMemberSlip_subtitle =>
      'Share digital voting slips by family';

  @override
  String get familyMemberSlip_emptyTitle => 'No Families Available';

  @override
  String get familyMemberSlip_emptySubtitle =>
      'No family clusters are loaded in the directory.';

  @override
  String get familySlip_subtitle => 'Send family slips directly via WhatsApp';

  @override
  String get familySlip_emptyTitle => 'No Families Found';

  @override
  String get familySlip_emptySubtitle =>
      'No family clusters were found in this directory.';

  @override
  String get familyVoting_subtitle => 'Group-wise family voting rolls';

  @override
  String get familyVoting_emptySubtitle =>
      'No family voting groups found in this directory.';

  @override
  String get familyWise_subtitle => 'Browse families grouped by surname';

  @override
  String get familyWise_emptyTitle => 'No Family Groups Found';

  @override
  String get familyWise_emptySubtitle =>
      'No family groups match the current filters.';

  @override
  String group_allBoothNumbers(String count) {
    return 'All Booth Numbers ($count)';
  }

  @override
  String group_partBoothNumber(String ac) {
    return 'Part / Booth No. $ac';
  }

  @override
  String group_categoriesCount(String count) {
    return '$count categories';
  }

  @override
  String get group_loadingCategories => 'Loading voter categories...';

  @override
  String get group_noMatchingCategories => 'No Matching Categories';

  @override
  String get group_noMatchingSubtitle =>
      'No groups match your current search or booth filter.';

  @override
  String get group_tapCategoryHint =>
      'Tap any category to view filtered voters';

  @override
  String get group_unableToLoadCategories => 'Unable to load categories';

  @override
  String group_votersCount(String count) {
    return '$count voters';
  }

  @override
  String get language_englishShort => 'EN';

  @override
  String login_encryptedSession(String appName, String version) {
    return '$appName v$version • Encrypted Session';
  }

  @override
  String get map_boundaryTools => 'Ward Boundary Tools';

  @override
  String map_centerTooltip(String ward) {
    return 'Center on Ward $ward';
  }

  @override
  String map_customCount(String count) {
    return 'Custom ($count)';
  }

  @override
  String map_subtitle(String ward) {
    return 'Ward $ward Boundary & Coordinate Tracing';
  }

  @override
  String get map_tapInspectOrTrace =>
      'Tap map to inspect coordinates or trace a custom zone';

  @override
  String map_tapToPlace(String count) {
    return 'Tap anywhere on the map to place points ($count added)';
  }

  @override
  String get map_tracingActive => 'Manual Tracing Active';

  @override
  String map_wardLabel(String ward) {
    return 'Ward $ward';
  }

  @override
  String get notification_allCaughtUp => 'All caught up — no pending alerts';

  @override
  String notification_unreadAlerts(String count) {
    return '$count unread alerts';
  }

  @override
  String get query_headerSubtitle =>
      'Submit feedback or track official responses';

  @override
  String get query_headerTitle => 'Support & Queries';

  @override
  String get reports_catAll => 'All';

  @override
  String get reports_catDemographics => 'Demographics';

  @override
  String get reports_catFamily => 'Family';

  @override
  String get reports_catLocation => 'Location';

  @override
  String get reports_catVoterLists => 'Voter Lists';

  @override
  String get reports_emptySubtitle =>
      'No reports match your selected filter or search query.';

  @override
  String get reports_resetFilters => 'Reset Filters';

  @override
  String get scanner_alignFrame => 'Align Voter ID / QR code inside the frame';

  @override
  String get scanner_qrTitle => 'QR & ID Scanner';

  @override
  String get search_emptySubtitle =>
      'Try refining your search query or booth filters.';

  @override
  String get search_subtitle => 'Live filter across 15+ voter attributes';

  @override
  String search_unableToLoad(String error) {
    return 'Unable to load search directory: $error';
  }

  @override
  String get settings_subtitle => 'Account, display & application preferences';

  @override
  String get special_emptySubtitle =>
      'No voters are marked as priority in this booth.';

  @override
  String get special_loadingPriority => 'Loading priority voters...';

  @override
  String special_priorityCount(String count) {
    return '$count priority voters';
  }

  @override
  String get special_unableToLoad => 'Unable to load priority list';

  @override
  String get splash_officialPortal => 'Official Electoral Management Portal';

  @override
  String splash_version(String version) {
    return 'Version $version';
  }

  @override
  String get stats_ageSubtitle => 'Voter count segmented by age brackets';

  @override
  String get stats_genderSubtitle =>
      'Percentage share across male & female voters';

  @override
  String get stats_subtitle => 'Real-time electoral demographics breakdown';

  @override
  String get surveyForm_comingSoon =>
      'Targeted batch voter survey form is coming in the next update.';

  @override
  String get surveyForm_subtitle => 'Targeted voter survey workflow';

  @override
  String get survey_dashboardSubtitle =>
      'Field survey tracking & outreach logs';

  @override
  String get survey_formSubtitle => 'Capture voter outreach & feedback';

  @override
  String get survey_latestSubmissions => 'Latest field submissions';

  @override
  String get survey_nameWiseSubtitle =>
      'Name-based field survey workflows are coming soon.';

  @override
  String get survey_newVoterSurvey => 'New Voter Survey';

  @override
  String get survey_pendingReview => 'Pending Review';

  @override
  String get survey_societyWiseSubtitle =>
      'Society-level survey workflows are coming soon.';

  @override
  String get survey_startDesc =>
      'Record voter preferences, issues, and suggestions directly from the field.';

  @override
  String get survey_startTitle => 'Start a Field Survey';

  @override
  String users_authorizedCount(String count) {
    return '$count authorized';
  }

  @override
  String users_lastActiveOn(String date) {
    return 'Last active: $date';
  }

  @override
  String get users_noMatchSubtitle => 'No users match your search filter.';

  @override
  String get users_subtitle => 'Authorized field team & survey logs';

  @override
  String users_surveyLogsFor(String name) {
    return 'Survey Logs • $name';
  }

  @override
  String get voter_profileHeader => 'Voter Profile';

  @override
  String get voter_residentialAddress => 'Residential Address';

  @override
  String get voter_serialNo => 'Serial No.';

  @override
  String voter_valueCopied(String label, String value) {
    return '$label copied: $value';
  }

  @override
  String get common_refresh => 'Refresh';

  @override
  String get desktop_portal => 'Desktop Portal';

  @override
  String get desktop_fieldFamily => 'Field & Family';

  @override
  String get desktop_collapseSidebar => 'Collapse Sidebar';

  @override
  String get desktop_expandSidebar => 'Expand Sidebar';

  @override
  String get desktop_administrator => 'Administrator';

  @override
  String desktop_portalSubtitle(String appName, String date) {
    return '$appName Portal • $date';
  }

  @override
  String get desktop_quickJumpShort => 'Quick jump...';

  @override
  String get desktop_quickJumpFull => 'Jump to any report or module...';

  @override
  String get desktop_paletteHint => 'Type a module, report, or action...';

  @override
  String get desktop_noMatchingModules => 'No matching modules';

  @override
  String get desktop_catCore => 'Core';

  @override
  String get desktop_catReports => 'Reports';

  @override
  String get desktop_catFilter => 'Filter';

  @override
  String get desktop_catTools => 'Tools';

  @override
  String get desktop_catSystem => 'System';

  @override
  String get desktop_refreshStats => 'Refresh Stats';

  @override
  String get desktop_boothAnalytics => 'Booth Analytics';

  @override
  String get desktop_viewBadge => 'VIEW';

  @override
  String get desktop_demographics => 'Demographics';

  @override
  String get desktop_chartsBadge => 'CHARTS';

  @override
  String desktop_reportsCount(String count) {
    return '$count Reports';
  }

  @override
  String get desktop_selectVoterTitle => 'Select a Voter';

  @override
  String get desktop_selectVoterSubtitle =>
      'Click any voter from the list on the left to view full details.';

  @override
  String get desktop_electoralDetails => 'Electoral Details';

  @override
  String get desktop_loginTagline =>
      'Official Electoral & Booth Management Desktop Portal';

  @override
  String get desktop_featLookupTitle => 'Instant Voter Lookup';

  @override
  String get desktop_featLookupDesc =>
      'Search across voter rolls, part numbers, and booths.';

  @override
  String get desktop_featAnalyticsTitle => 'Demographic & Booth Analytics';

  @override
  String get desktop_featAnalyticsDesc =>
      'Visual age, gender, caste, and address breakdowns.';

  @override
  String get desktop_featSyncTitle => 'Unified Mobile & Desktop Sync';

  @override
  String get desktop_featSyncDesc =>
      'One directory codebase synced seamlessly with Supabase.';

  @override
  String desktop_loginFooter(String version) {
    return 'Version $version • Krishna Consultant, Pune';
  }

  @override
  String get settings_toolsTitle => 'Support, Alerts & Tools';

  @override
  String get settings_notificationsDesc => 'View recent voter & survey alerts';

  @override
  String get settings_scannerDesc => 'Scan Voter ID or QR codes';

  @override
  String get scanner_desktopNote =>
      'Live camera barcode scanning is available on mobile devices. On desktop, you can select an image file or search voters directly by EPIC ID.';

  @override
  String get scanner_selectImage => 'Select Image';

  @override
  String get scanner_searchById => 'Search by ID';

  @override
  String group_allPartBooths(String count) {
    return 'All Part / Booth Numbers ($count)';
  }

  @override
  String group_partBoothItem(String ac) {
    return 'Part / Booth $ac';
  }

  @override
  String duplicate_clustersTitle(String count) {
    return '$count Duplicate Clusters';
  }

  @override
  String special_votersTitle(String count) {
    return '$count Special Voters';
  }

  @override
  String get survey_backToSurveys => 'Back to Surveys';

  @override
  String get survey_createFormTitle => 'New Non-Voter Survey Form';

  @override
  String get survey_newSurveyBtn => 'New Survey';

  @override
  String get survey_profession => 'Profession';

  @override
  String get familyWise_moduleTitle => 'Family Wise Module';

  @override
  String get familyWise_comingSoon =>
      'Household grouping and family analytics are coming in the next update.';

  @override
  String get familySlip_generatorTitle => 'Family Slip Generator';

  @override
  String get familySlip_comingSoon =>
      'Printable family polling slips are coming in the next update.';

  @override
  String get familySlip_subtitleShort => 'Printable household polling slips';

  @override
  String get familyVoting_comingSoon =>
      'Household voting status tracking is coming in the next update.';

  @override
  String get familyVoting_subtitleShort =>
      'Household voting status & outreach tracking';

  @override
  String get familyMemberSlip_comingSoon =>
      'Member-level polling slip generation is coming in the next update.';

  @override
  String get familyMemberSlip_subtitleShort =>
      'Individual slips grouped by household';

  @override
  String get search_ageFrom => 'Age From';

  @override
  String get search_ageTo => 'Age To';

  @override
  String get search_allGenders => 'All Genders';

  @override
  String get common_apply => 'Apply';

  @override
  String get voter_relation => 'Relation';

  @override
  String get voter_relationType => 'Relation Type';

  @override
  String get voter_relFather => 'Father';

  @override
  String get voter_relHusband => 'Husband';

  @override
  String get voter_relMother => 'Mother';

  @override
  String get voter_relWife => 'Wife';

  @override
  String get voter_relOther => 'Other';

  @override
  String get voter_relGuardian => 'Guardian';

  @override
  String get voter_familyMembers => 'Family Members';

  @override
  String get voter_noFamilyMembers =>
      'No other family members found in this booth/household.';

  @override
  String get voter_relSon => 'Son';

  @override
  String get voter_relDaughter => 'Daughter';

  @override
  String get voter_relBrother => 'Brother';

  @override
  String get voter_relSister => 'Sister';

  @override
  String get voter_relHead => 'Head';

  @override
  String get voter_relDaughterInLaw => 'Daughter-in-Law';

  @override
  String get voter_relGrandson => 'Grandson';

  @override
  String get voter_relGranddaughter => 'Granddaughter';

  @override
  String get voter_relGranddaughterInLaw => 'Grandson\'s Wife';

  @override
  String get voter_relSisterInLaw => 'Sister-in-Law';

  @override
  String get voter_relNephew => 'Nephew';

  @override
  String get voter_relNiece => 'Niece';

  @override
  String get voter_relGreatGrandson => 'Great-Grandson';

  @override
  String get voter_relGreatGranddaughter => 'Great-Granddaughter';

  @override
  String get voter_relRelative => 'Family';

  @override
  String get voter_acNo => 'AC No.';

  @override
  String get voter_birthday => 'Birthday';

  @override
  String get voter_campaignSurveyTitle => 'Survey & Campaign Status';

  @override
  String get voter_votingStatus => 'Voting Status';

  @override
  String get voter_visitedBy => 'Visited By / Worker';

  @override
  String get voter_favourStatus => 'Favour Status';

  @override
  String get voter_surveyStatus => 'Survey Status';

  @override
  String get voter_roleTag => 'Role / Wing Tag';

  @override
  String get voter_specialVoter => 'Special Voter';

  @override
  String get voter_deceased => 'Deceased';

  @override
  String get voter_yes => 'Yes';

  @override
  String get voter_visited => 'Visited';

  @override
  String get voter_notVisited => 'Pending';

  @override
  String get voter_editDetails => 'Edit Details';

  @override
  String get voter_updateDetails => 'Update Details';

  @override
  String get voter_editExistingTitle => 'Edit Existing Details';

  @override
  String get voter_editExistingSubtitle =>
      'Modify information currently available on this voter profile.';

  @override
  String get voter_updateMissingTitle => 'Update Missing Details';

  @override
  String get voter_updateMissingSubtitle =>
      'Fill in information that is not yet available on this voter profile.';

  @override
  String get voter_noExistingEditable =>
      'No existing editable fields found. Use Update Details to add information.';

  @override
  String get voter_allFieldsFilled =>
      'All fields are already filled. Use Edit Details to modify them.';

  @override
  String get voter_fullNameLocal => 'Full Name (Regional)';

  @override
  String get voter_fullNameEng => 'Full Name (English)';

  @override
  String get voter_relationLocal => 'Relation Name (Regional)';

  @override
  String get voter_relationEng => 'Relation Name (English)';

  @override
  String get voter_saveChanges => 'Save Changes';

  @override
  String get voter_saving => 'Saving...';

  @override
  String get voter_detailsUpdated => 'Voter details updated';

  @override
  String get team_title => 'My Team';

  @override
  String get team_subtitle => 'Manage team IDs & feature access';

  @override
  String get team_addMember => 'Add Member';

  @override
  String get team_editMember => 'Edit Member';

  @override
  String get team_deleteMember => 'Remove Member';

  @override
  String team_deleteConfirm(String name) {
    return 'Remove $name from this workspace?';
  }

  @override
  String get team_loginId => 'Login ID';

  @override
  String get team_loginIdHint => 'e.g. booth_01 or email';

  @override
  String get team_password => 'Password';

  @override
  String get team_newPasswordHint => 'Blank to keep current';

  @override
  String get team_role => 'Role';

  @override
  String get team_status => 'Status';

  @override
  String get team_active => 'Active';

  @override
  String get team_suspended => 'Suspended';

  @override
  String get team_fullAccess => 'Full Access';

  @override
  String team_selectedFeatures(String count) {
    return '$count features';
  }

  @override
  String get team_selectAll => 'All';

  @override
  String get team_clearAll => 'None';

  @override
  String get team_noMembers => 'No Team Members';

  @override
  String get team_noMembersSubtitle => 'Add a member ID and select features.';

  @override
  String get team_credentialsReady => 'Account Created';

  @override
  String get team_featurePermissions => 'Feature Access';

  @override
  String get special_listTitle => 'Special Voters List';

  @override
  String get special_addVoter => 'Add Voter';

  @override
  String get special_selectVoterTitle => 'Add Special Voter';

  @override
  String get special_addBtn => 'Add';

  @override
  String get special_addedSuccess => 'Voter added to special list';

  @override
  String get special_completed => 'Completed';

  @override
  String get special_allStatus => 'All Status';

  @override
  String get special_addToSpecial => 'Add to Special Voters';

  @override
  String get special_selectLoaded => 'Select Loaded';

  @override
  String special_addSelectedCount(String count) {
    return 'Add Selected ($count)';
  }

  @override
  String special_addedMultipleSuccess(String count) {
    return '$count voters added to special list';
  }

  @override
  String get voter_addToSpecial => 'Add Special';

  @override
  String get voter_removeFromSpecial => 'Special Voter';

  @override
  String get offline_title => 'Offline Local Database';

  @override
  String get offline_downloadDesc =>
      'Download voters once to run search & lists locally in milliseconds. Only edits sync with server.';

  @override
  String get offline_downloadBtn => 'Download Offline Data';

  @override
  String get offline_redownloadBtn => 'Re-download All Data';

  @override
  String offline_downloading(String done, String total) {
    return 'Downloading $done / $total voters...';
  }

  @override
  String offline_ready(String count) {
    return 'Offline Ready ($count voters)';
  }

  @override
  String get offline_syncNow => 'Sync Updates';

  @override
  String get offline_deleteBtn => 'Delete Offline Data';

  @override
  String offline_pendingEdits(String count) {
    return '$count pending server edits';
  }

  @override
  String offline_syncSuccess(String pushed, String pulled) {
    return 'Synced: $pushed uploaded, $pulled updated';
  }

  @override
  String get offline_setupTitle => 'Download Tenant Voter Data';

  @override
  String get offline_setupSubtitle =>
      'Your device is in 0-state. Download this constituency\'s voter database once to run all searches, lists, and reports locally. Only edits sync with the server.';

  @override
  String get offline_zeroStateBadge => '0 Voters Loaded · Setup Required';

  @override
  String get offline_checkingLocal => 'Checking local constituency database...';
}
