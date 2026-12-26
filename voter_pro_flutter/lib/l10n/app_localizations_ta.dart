// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appName => 'வோட்டர்ஸ் ப்ரோ';

  @override
  String get login_welcome => 'மீண்டும் வரவேற்கிறோம்';

  @override
  String get login_subtitle => 'வோட்டர்ஸ் ப்ரோ-ல் தொடர உள்நுழையவும்';

  @override
  String get login_portalSubtitle => 'அதிகாரப்பூர்வ நிர்வாக தளம்';

  @override
  String get login_authorizedOnly => 'அங்கீகரிக்கப்பட்ட அணுகல் மட்டும்';

  @override
  String get login_fullName => 'முழு பெயர்';

  @override
  String get login_fullNamePlaceholder => 'உங்கள் முழு பெயரை உள்ளிடவும்';

  @override
  String get login_nameRequired => 'பெயர் தேவை';

  @override
  String get login_mobile => 'மொபைல் எண்';

  @override
  String get login_mobilePlaceholder => 'மொபைல் எண்ணை உள்ளிடவும்';

  @override
  String get login_mobileRequired => 'மொபைல் எண் தேவை';

  @override
  String get login_email => 'மின்னஞ்சல் (விரும்பினால்)';

  @override
  String get login_emailPlaceholder => 'மின்னஞ்சல் முகவரியை உள்ளிடவும்';

  @override
  String get login_activationKey => 'செயல்படுத்தல் விசை';

  @override
  String get login_activationKeyPlaceholder =>
      'செயல்படுத்தல் விசையை உள்ளிடவும்';

  @override
  String get login_keyRequired => 'பாதுகாப்பு விசை தேவை';

  @override
  String get login_submit => 'உள்நுழைக';

  @override
  String get login_authenticate => 'சரிபார்க்கவும்';

  @override
  String get login_loading => 'உள்நுழைகிறது...';

  @override
  String get login_error => 'உள்நுழைவு தோல்வியுற்றது';

  @override
  String get login_invalidKey =>
      'தவறான செயல்படுத்தல் விசை. சரியான விசையை உள்ளிடவும்.';

  @override
  String login_copyright(String year) {
    return '© $year வோட்டர்ஸ் ப்ரோ நுண்ணறிவு அமைப்புகள்';
  }

  @override
  String get nav_home => 'முகப்பு';

  @override
  String get nav_stats => 'புள்ளிவிவரம்';

  @override
  String get nav_users => 'பயனர்கள்';

  @override
  String get dashboard_title => 'டாஷ்போர்டு';

  @override
  String get dashboard_search => 'வாக்காளர்களை தேடுங்கள்';

  @override
  String get dashboard_reports => 'அறிக்கைகள்';

  @override
  String get dashboard_statistics => 'புள்ளிவிவரங்கள்';

  @override
  String get dashboard_users => 'பயனர் மேலாண்மை';

  @override
  String get dashboard_settings => 'அமைப்புகள்';

  @override
  String get dashboard_survey => 'கணக்கெடுப்பு';

  @override
  String get dashboard_map => 'வார்டு வரைபடம்';

  @override
  String get dashboard_about => 'எங்களைப் பற்றி';

  @override
  String get dashboard_query => 'வினவல்';

  @override
  String get dashboard_boothMgt => 'வாக்குச்சாவடி மேலாண்மை';

  @override
  String get dashboard_boothMgtDesc =>
      'வாக்குப்பதிவு, நிலுவை மற்றும் குடும்ப பட்டியல்';

  @override
  String get dashboard_electionMgt => 'தேர்தல் மேலாண்மை';

  @override
  String get dashboard_electionMgtDesc =>
      'ஒதுக்கீடு, ஆதரவு, பிரச்சனைகள் & செய்தி';

  @override
  String get dashboard_logout => 'வெளியேறு';

  @override
  String dashboard_bannerNotFound(String number) {
    return 'பதாகை $number கிடைக்கவில்லை';
  }

  @override
  String get search_title => 'வாக்காளர்களை தேடுங்கள்';

  @override
  String get search_placeholder =>
      'பெயர், வாக்காளர் அடையாள எண் மூலம் தேடுங்கள்...';

  @override
  String get search_noResults => 'வாக்காளர்கள் கிடைக்கவில்லை';

  @override
  String get search_loading => 'தேடுகிறது...';

  @override
  String search_showingRecords(String count) {
    return 'காட்டப்படும் பதிவுகள்: $count';
  }

  @override
  String get reports_title => 'அறிக்கைகள்';

  @override
  String get reports_subtitle =>
      'சிறந்த தகவல்கள் மற்றும் பகுப்பாய்வுகளை உருவாக்கவும்.';

  @override
  String get reports_searchPlaceholder => 'அறிக்கைகளைத் தேடுங்கள்...';

  @override
  String get reports_noReportsFound => 'அறிக்கைகள் எதுவும் கிடைக்கவில்லை.';

  @override
  String get reports_addressWise => 'முகவரி வாரியாக';

  @override
  String get reports_casteWise => 'சாதி வாரியாக';

  @override
  String get reports_familyWise => 'குடும்ப வாரியான சீட்டு';

  @override
  String get reports_lastNameWise => 'கடைசி பெயர் வாரியாக';

  @override
  String get reports_houseNumberWise => 'வீட்டு எண் வாரியாக';

  @override
  String get reports_nagarWise => 'நகர் வாரியாக';

  @override
  String get reports_societyWise => 'சொசைட்டி வாரியாக';

  @override
  String get reports_educationWise => 'கல்வி வாரியாக';

  @override
  String get reports_professionWise => 'தொழில் வாரியாக';

  @override
  String get reports_familySlip => 'குடும்ப சீட்டு';

  @override
  String get reports_familyVoting => 'குடும்ப வாக்கு பட்டியல்';

  @override
  String get reports_familyMemberSlip => 'குடும்ப உறுப்பினர் சீட்டு';

  @override
  String get reports_duplicate => 'நகல் வாக்காளர்கள்';

  @override
  String get reports_special => 'சிறப்பு வாக்காளர்கள்';

  @override
  String get settings_title => 'அமைப்புகள்';

  @override
  String get settings_language => 'மொழி';

  @override
  String get settings_theme => 'தீம்';

  @override
  String get settings_about => 'பயன்பாட்டைப் பற்றி';

  @override
  String get settings_logout => 'வெளியேறு';

  @override
  String get common_back => 'பின்';

  @override
  String get common_save => 'சேமி';

  @override
  String get common_cancel => 'ரத்து செய்';

  @override
  String get common_delete => 'நீக்கு';

  @override
  String get common_edit => 'திருத்து';

  @override
  String get common_close => 'மூடு';

  @override
  String get common_ok => 'சரி';

  @override
  String get common_done => 'முடிந்தது';

  @override
  String get common_select => 'தேர்ந்தெடு';

  @override
  String get common_others => 'மற்றவை';

  @override
  String get common_requiredField => 'இந்த புலம் கட்டாயமானது';

  @override
  String get common_comingSoonInProgress =>
      'விரைவில் வருகிறது — பணி நடைபெறுகிறது';

  @override
  String common_errorWithDetails(String error) {
    return 'பிழை: $error';
  }

  @override
  String get common_loading => 'ஏற்றுகிறது...';

  @override
  String get common_error => 'பிழை ஏற்பட்டது';

  @override
  String get common_retry => 'மீண்டும் முயற்சி செய்';

  @override
  String get common_noData => 'தரவு இல்லை';

  @override
  String get common_export => 'ஏற்றுமதி';

  @override
  String get common_search => 'தேடு';

  @override
  String get common_filter => 'வடிகட்டி';

  @override
  String get common_total => 'மொத்தம்';

  @override
  String get gender_male => 'ஆண்';

  @override
  String get gender_female => 'பெண்';

  @override
  String get gender_other => 'மற்றவை';

  @override
  String get voter_id => 'வாக்காளர் அடையாள எண்';

  @override
  String get voter_name => 'பெயர்';

  @override
  String get voter_age => 'வயது';

  @override
  String voter_ageYears(String age) {
    return '$age வயது';
  }

  @override
  String voter_partChip(String partNo) {
    return 'பாகம் $partNo';
  }

  @override
  String get voter_personalInfo => 'தனிப்பட்ட தகவல்';

  @override
  String get voter_detailsTitle => 'வாக்காளர் விவரங்கள்';

  @override
  String get voter_gender => 'பாலினம்';

  @override
  String get voter_address => 'முகவரி';

  @override
  String get voter_mobile => 'மொபைல்';

  @override
  String get voter_caste => 'சாதி';

  @override
  String get voter_education => 'கல்வி';

  @override
  String get voter_profession => 'தொழில்';

  @override
  String get voter_partNo => 'பகுதி எண்';

  @override
  String get voter_sectionNo => 'பிரிவு எண்';

  @override
  String get voter_boothAddress => 'வாக்குச்சாவடி முகவரி';

  @override
  String get voter_houseNumber => 'வீட்டு எண்';

  @override
  String get voter_nagar => 'நகர்';

  @override
  String get voter_society => 'சொசைட்டி';

  @override
  String get language_english => 'English';

  @override
  String get language_hindi => 'हिंदी';

  @override
  String get language_marathi => 'मराठी';

  @override
  String get language_tamil => 'தமிழ்';

  @override
  String get reports_nameWise => 'பெயர் வாரியாக';

  @override
  String get reports_alphabetical => 'அகரவரிசைப்படி';

  @override
  String get reports_boothWise => 'சாவடி வாரியாக';

  @override
  String get reports_ageWise => 'வயது வாரியாக';

  @override
  String get reports_mobileWise => 'மொபைல் எண் வாரியாக';

  @override
  String get reports_favourWise => 'ஆதரவு வாரியாக';

  @override
  String get reports_deadVoters => 'இறந்த வாக்காளர்கள்';

  @override
  String get reports_birthday => 'பிறந்தநாள்';

  @override
  String get reports_nonVoters => 'வாக்களிக்காதவர்கள்';

  @override
  String get reports_visited => 'பார்வையிட்டவர்கள்';

  @override
  String get reports_partyWorker => 'கட்சி ஊழியர்';

  @override
  String get greeting_morning => 'காலை வணக்கம்,';

  @override
  String get greeting_afternoon => 'மதிய வணக்கம்,';

  @override
  String get greeting_evening => 'மாலை வணக்கம்,';

  @override
  String get dashboard_totalVoters => 'மொத்த வாக்காளர்கள்';

  @override
  String get dashboard_votedToday => 'இன்று வாக்களித்தவர்கள்';

  @override
  String get dashboard_adminActions => 'நிர்வாக நடவடிக்கைகள்';

  @override
  String get dashboard_adminActionsDesc =>
      'வாக்காளர் தரவை திறமையாக நிர்வகிக்கவும்';

  @override
  String get dashboard_reportsDesc => 'அனைத்து அறிக்கைகள்';

  @override
  String get dashboard_searchDesc => 'பெயர்/அடையாள எண் மூலம் தேடுக';

  @override
  String get dashboard_usersDesc => 'பயனர்களை நிர்வகிக்கவும்';

  @override
  String get dashboard_statisticsDesc => 'புள்ளிவிவரங்களை காண்க';

  @override
  String get dashboard_surveyDesc => 'கணக்கெடுப்பு நடத்துக';

  @override
  String get dashboard_queryDesc => 'தனிப்பயன் வினவல்கள்';

  @override
  String get dashboard_aboutDesc => 'பயன்பாடு பற்றிய தகவல்';

  @override
  String get dashboard_mapDesc => 'வரைபடத்தில் காண்க';

  @override
  String get dashboard_officialUser => 'அதிகாரபூர்வ பயனர்';

  @override
  String get stats_exportComingSoon => 'ஏற்றுமதி வசதி விரைவில் வரும்';

  @override
  String get stats_rpcErrorText =>
      'புள்ளிவிவரங்களை ஏற்றுவதில் பிழை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get stats_totalBooths => 'மொத்த சாவடிகள்';

  @override
  String get stats_tabAge => 'வயது';

  @override
  String get stats_tabGender => 'பாலினம்';

  @override
  String get stats_tabCounters => 'கவுண்டர்கள்';

  @override
  String get stats_noAgeData => 'வயது தரவு கிடைக்கவில்லை';

  @override
  String get stats_ageDistribution => 'வயது விநியோகம்';

  @override
  String get stats_years => 'ஆண்டுகள்';

  @override
  String get stats_noGenderData => 'பாலின தரவு கிடைக்கவில்லை';

  @override
  String get stats_genderDistribution => 'பாலின விநியோகம்';

  @override
  String get stats_comingSoonTitle => 'விரைவில்';

  @override
  String get stats_comingSoonDesc =>
      'மேம்பட்ட பகுப்பாய்வு அடுத்த புதுப்பிப்பில் கிடைக்கும்.';

  @override
  String get users_error =>
      'பயனர்களை ஏற்றுவதில் பிழை. மீண்டும் முயற்சிக்கவும்.';

  @override
  String get users_permissionsTitle => 'பயனர் அனுமதிகள்';

  @override
  String get users_unknownUser => 'தெரியாத பயனர்';

  @override
  String get users_availablePermissions => 'கிடைக்கும் அனுமதிகள்';

  @override
  String get users_permDashboard => 'டாஷ்போர்டு அணுகல்';

  @override
  String get users_permReport => 'அறிக்கை உருவாக்கம்';

  @override
  String get users_permUserMgmt => 'பயனர் மேலாண்மை';

  @override
  String get users_permSurvey => 'கணக்கெடுப்பு உருவாக்கம்';

  @override
  String get users_permExport => 'தரவு ஏற்றுமதி';

  @override
  String get users_permSettings => 'அமைப்புகள் அணுகல்';

  @override
  String get users_permissionsSaved => 'அனுமதிகள் வெற்றிகரமாக சேமிக்கப்பட்டன';

  @override
  String get users_searchPlaceholder => 'பயனர்களைத் தேடுக...';

  @override
  String get users_noUsersFound => 'பயனர்கள் கிடைக்கவில்லை';

  @override
  String get users_unknown => 'தெரியவில்லை';

  @override
  String get users_notProvided => 'வழங்கப்படவில்லை';

  @override
  String get users_statusActive => 'செயலில்';

  @override
  String get users_email => 'மின்னஞ்சல்';

  @override
  String get users_lastLogin => 'கடைசி உள்நுழைவு';

  @override
  String get users_btnAccess => 'அணுகல்';

  @override
  String get users_btnActivity => 'செயல்பாடு';

  @override
  String get settings_savedSuccessfully =>
      'அமைப்புகள் வெற்றிகரமாக சேமிக்கப்பட்டன';

  @override
  String get settings_tabGeneral => 'பொது';

  @override
  String get settings_tabNotifications => 'அறிவிப்புகள்';

  @override
  String get settings_tabSecurity => 'பாதுகாப்பு';

  @override
  String get settings_tabData => 'தரவு';

  @override
  String get settings_generalTitle => 'பொது அமைப்புகள்';

  @override
  String get settings_appNameField => 'பயன்பாட்டு பெயர்';

  @override
  String get settings_appNameValue => 'வாக்காளர் மேலாண்மை அமைப்பு';

  @override
  String get settings_orgField => 'அமைப்பு';

  @override
  String get settings_orgValue => 'அரசியல் கட்சி அமைப்பு';

  @override
  String get settings_themeLight => 'லைட் தீம்';

  @override
  String get settings_themeDark => 'டார்க் தீம்';

  @override
  String get settings_themeSystem => 'கணினி இயல்புநிலை';

  @override
  String get settings_notifTitle => 'அறிவிப்புகள்';

  @override
  String get settings_notifPush => 'புஷ் அறிவிப்புகள்';

  @override
  String get settings_notifPushDesc =>
      'சாதனத்தில் புஷ் விழிப்பூட்டல்களைப் பெறவும்';

  @override
  String get settings_notifEmail => 'மின்னஞ்சல் அறிவிப்புகள்';

  @override
  String get settings_notifEmailDesc =>
      'தினசரி மற்றும் வாராந்திர சுருக்கங்களைப் பெறவும்';

  @override
  String get settings_notifSms => 'குறுஞ்செய்தி அறிவிப்புகள்';

  @override
  String get settings_notifSmsDesc =>
      'குறுஞ்செய்தி மூலம் முக்கியமான விழிப்பூட்டல்களைப் பெறவும்';

  @override
  String get settings_notifSurvey => 'கணக்கெடுப்பு நினைவூட்டல்கள்';

  @override
  String get settings_notifSurveyDesc =>
      'நிலுவையில் உள்ள கணக்கெடுப்புகள் பற்றி அறிவிப்பைப் பெறவும்';

  @override
  String get settings_securityTitle => 'பாதுகாப்பு';

  @override
  String get settings_secAutoLogout => 'தானியங்கு வெளியேற்றம்';

  @override
  String get settings_secAutoLogoutDesc =>
      'செயலற்ற தன்மைக்குப் பிறகு தானாக வெளியேறவும்';

  @override
  String get settings_secLogoutTime => 'வெளியேறும் நேரம்';

  @override
  String get settings_time15m => '௧௫ நிமிடங்கள்';

  @override
  String get settings_time30m => '௩௦ நிமிடங்கள்';

  @override
  String get settings_time1h => '௧ மணி நேரம்';

  @override
  String get settings_time2h => '௨ மணி நேரம்';

  @override
  String get settings_sec2FA => 'இரண்டு காரணி அங்கீகாரம்';

  @override
  String get settings_sec2FADesc => 'உள்நுழைவுக்கு ஒருமுறை கடவுச்சொல் தேவை';

  @override
  String get settings_secBiometric => 'பயோமெட்ரிக் அங்கீகாரம்';

  @override
  String get settings_secBiometricDesc =>
      'கைரேகை / முக அடையாளத்தைப் பயன்படுத்தவும்';

  @override
  String get settings_dataTitle => 'தரவு & காப்புப்பிரதி';

  @override
  String get settings_dataAutoBackup => 'தானியங்கு காப்புப்பிரதி';

  @override
  String get settings_dataAutoBackupDesc =>
      'கிளவுடில் தரவை தானாக காப்புப் பிரதி எடுக்கவும்';

  @override
  String get settings_dataBackupFreq => 'காப்பு அதிர்வெண்';

  @override
  String get settings_freqHourly => 'மணிநேர அடிப்படையில்';

  @override
  String get settings_freqDaily => 'தினசரி';

  @override
  String get settings_freqWeekly => 'வாராந்திர';

  @override
  String get settings_freqMonthly => 'மாதாந்திர';

  @override
  String get settings_dataRetention => 'தரவு தக்கவைப்பு (நாட்கள்)';

  @override
  String get settings_dataExportFormat => 'இயல்புநிலை ஏற்றுமதி வடிவம்';

  @override
  String get settings_formatExcel => 'எக்செல் (.xlsx)';

  @override
  String get settings_formatCsv => 'சி.எஸ்.வி';

  @override
  String get settings_formatPdf => 'பி.டி.எஃப்';

  @override
  String get settings_formatJson => 'ஜே.எஸ்.ஓ.என்';

  @override
  String get settings_dataSyncing => 'கிளவுட் மூலம் தரவை ஒத்திசைக்கிறது...';

  @override
  String get settings_dataSyncBtn => 'கிளவுட் மூலம் ஒத்திசைக்கவும்';

  @override
  String get notification_title => 'அறிவிப்புகள்';

  @override
  String get notification_markAsRead => 'அனைத்தையும் படித்ததாகக் குறி';

  @override
  String get notification_markAsReadSuccess =>
      'அனைத்து அறிவிப்புகளும் படித்ததாகக் குறிக்கப்பட்டன';

  @override
  String get notification_noNotifications => 'இதுவரை அறிவிப்புகள் இல்லை';

  @override
  String get notification_type_info => 'தகவல்';

  @override
  String get notification_type_success => 'வெற்றி';

  @override
  String get notification_type_warning => 'எச்சரிக்கை';

  @override
  String get notification_type_event => 'நிகழ்வு';

  @override
  String get notification_ago_m => 'நி. முன்';

  @override
  String get notification_ago_h => 'ம. முன்';

  @override
  String get notification_ago_d => 'நா. முன்';

  @override
  String get notification_item1Title => 'புதிய வாக்காளர் சேர்க்கப்பட்டார்';

  @override
  String notification_item1Msg(String ward) {
    return 'வார்டு $ward-ல் புதிய வாக்காளர் பதிவு செய்யப்பட்டுள்ளார்.';
  }

  @override
  String get notification_item2Title => 'கணக்கெடுப்பு முடிந்தது';

  @override
  String notification_item2Msg(String booth) {
    return 'சாவடி $booth-க்கான சாவடி அளவிலான கணக்கெடுப்பு இப்போது முடிந்துள்ளது.';
  }

  @override
  String get notification_item3Title => 'கணினி புதுப்பிப்பு';

  @override
  String notification_item3Msg(String version) {
    return 'பயன்பாட்டு பதிப்பு $version இப்போது பதிவிறக்கத்திற்குக் கிடைக்கிறது.';
  }

  @override
  String get notification_item4Title => 'கூட்ட நினைவூட்டல்';

  @override
  String notification_item4Msg(String time) {
    return 'நாளை $time மணிக்கு கட்சிப் பணியாளர் கூட்டம் திட்டமிடப்பட்டுள்ளது.';
  }

  @override
  String get notification_time10Am => 'காலை ௧௦';

  @override
  String get about_companyName => 'கோட்கிராஃப்ட் சொல்யூஷன்ஸ்';

  @override
  String about_experienceBadge(String years) {
    return '$years+ ஆண்டுகள் அனுபவம்';
  }

  @override
  String about_description(String years, String candidates) {
    return 'கோட்கிராஃப்ட் சொல்யூஷன்ஸில் நவீன வணிகங்கள் மற்றும் நிறுவனங்களுக்கான வலை, மொபைல், AI மற்றும் எண்டர்பிரைஸ் மென்பொருட்களை நாங்கள் உருவாக்குகிறோம்.\n\n$years+ ஆண்டுகள் பொறியியல் அனுபவத்துடன் எங்கள் 6-படி செயல்முறை Discover → Plan → Design → Develop → Deploy → Support என அமைந்துள்ளது.\n\nமுதன்மை மதிப்புகள்: எளிமை • தரம் • ஒத்துழைப்பு • பொறுப்பு • தாக்கம்';
  }

  @override
  String get about_softwareTitle => 'தயாரிப்புகள் மற்றும் தீர்வுகள்';

  @override
  String get about_softwareIntro =>
      'கோட்கிராஃப்ட் சொல்யூஷன்ஸ் தேர்தல் மேலாண்மை, AI மற்றும் வணிக செயல்பாடுகளுக்கான நவீன டிஜிட்டல் தயாரிப்புகளை உருவாக்குகிறது:';

  @override
  String get about_software1 =>
      'கிருஷ்ணநீதி — அரசியல் மேலாண்மை தளம் (வெப் / கிளவுட்)';

  @override
  String get about_software2 =>
      'வோட்டர் கனெக்ட் ப்ரோ — தேர்தல் மேலாண்மை செயலி (Android / iOS)';

  @override
  String get about_software3 =>
      'பில்ட்விஷன் AI — 3D / AR / VR கட்டுமானத் தொழில்நுட்பம்';

  @override
  String get about_software4 =>
      'லெட்ஜர் ஓஎஸ் (LedgerOS) — கிளவுட் வணிக மேலாண்மை & ERP';

  @override
  String get about_servicesTitle => 'எங்கள் சேவைகள்';

  @override
  String get about_servicesDesc =>
      'மென்பொருள் பொறியியல், சிஸ்டம் ஆர்க்கிடெக்சர் மற்றும் UI/UX வடிவமைப்பிலிருந்து கஸ்டம் வெப் & மொபைல் செயலிகள், AI & ஆட்டோமேஷன் தீர்வுகள் மற்றும் 24/7 கிளவுட் ஆதரவு வரை அனைத்தையும் ஒரே கூரையின் கீழ் வழங்குகிறோம்.';

  @override
  String get about_contactUs => 'எங்களைத் தொடர்பு கொள்ள';

  @override
  String get about_office => 'புனே தலைமையகம்';

  @override
  String get about_officeAddress =>
      'விநாயக், பிளாட் எண் 1/13, தரைத்தளம், பிரபாத் ரோடு லேன் எண் 10, சஞ்சீவன் ஆயுர்வேத் அருகில், டெக்கான், புனே 411004, மகாராஷ்டிரா';

  @override
  String about_copyright(String year) {
    return '© $year கோட்கிராஃப்ட் சொல்யூஷன்ஸ். அனைத்து உரிமைகளும் பாதுகாக்கப்பட்டவை.';
  }

  @override
  String get query_userNotSynced =>
      'பயனர் இன்னும் தரவுத்தளத்துடன் ஒத்திசைக்கப்படவில்லை.';

  @override
  String query_errorFetching(String error) {
    return 'வினவல்களைப் பெறுவதில் பிழை: $error';
  }

  @override
  String get query_fillRequired => 'அனைத்து கட்டாய புலங்களையும் நிரப்பவும்';

  @override
  String get query_submitSuccess => 'வினவல் வெற்றிகரமாக சமர்ப்பிக்கப்பட்டது!';

  @override
  String query_errorSubmitting(String error) {
    return 'வினவலை சமர்ப்பிப்பதில் பிழை: $error';
  }

  @override
  String get query_submitTab => 'வினவல் சமர்ப்பி';

  @override
  String get query_myQueriesTab => 'எனது வினவல்கள்';

  @override
  String get query_submitNewTitle => 'புதிய வினவலைச் சமர்ப்பிக்கவும்';

  @override
  String get query_titleLabel => 'வினவல் தலைப்பு';

  @override
  String get query_titleHint => 'உங்கள் வினவலுக்கான சுருக்கமான தலைப்பு';

  @override
  String get query_categoryLabel => 'வகை';

  @override
  String get query_priorityLabel => 'முன்னுரிமை';

  @override
  String get query_descriptionLabel => 'விரிவான விளக்கம்';

  @override
  String get query_descriptionHint => 'உங்கள் வினவலை விரிவாக விவரிக்கவும்...';

  @override
  String get query_submitting => 'சமர்ப்பிக்கிறது...';

  @override
  String get query_noQueriesFound => 'வினவல்கள் எதுவும் கிடைக்கவில்லை';

  @override
  String get query_noQueriesDesc =>
      'நீங்கள் இன்னும் எந்த வினவல்களையும் சமர்ப்பிக்கவில்லை.';

  @override
  String get query_submitFirst => 'முதல் வினவலைச் சமர்ப்பிக்கவும்';

  @override
  String get query_noTitle => 'தலைப்பு இல்லை';

  @override
  String get query_generalCategory => 'பொது';

  @override
  String get query_officialResponse => 'அதிகாரப்பூர்வ பதில்';

  @override
  String get query_catBug => 'பிழை';

  @override
  String get query_catFeature => 'அம்சம்';

  @override
  String get query_catEnhancement => 'மேம்பாடு';

  @override
  String get query_catSupport => 'ஆதரவு';

  @override
  String get query_prioLow => 'குறைவு';

  @override
  String get query_prioMedium => 'நடுத்தரம்';

  @override
  String get query_prioHigh => 'அதிகம்';

  @override
  String get query_prioCritical => 'அவசரம்';

  @override
  String get query_statusUnderReview => 'பரிசீலனையில் உள்ளது';

  @override
  String get query_statusInProgress => 'நடைபெறுகிறது';

  @override
  String get query_statusCompleted => 'முடிந்தது';

  @override
  String get survey_submitSuccess =>
      'கணக்கெடுப்பு வெற்றிகரமாக சமர்ப்பிக்கப்பட்டது!';

  @override
  String get survey_newBtn => 'புதியது';

  @override
  String get survey_tabNonVoter => 'வாக்களிக்காதவர்';

  @override
  String get survey_tabNameWise => 'பெயர் வாரியாக';

  @override
  String get survey_tabSocietyWise => 'சொசைட்டி வாரியாக';

  @override
  String get survey_nameWiseTitle => 'பெயர் வாரியான கணக்கெடுப்பு';

  @override
  String get survey_societyWiseTitle => 'சொசைட்டி வாரியான கணக்கெடுப்பு';

  @override
  String get survey_noSurveys => 'கணக்கெடுப்புகள் இல்லை';

  @override
  String get survey_noSurveysDesc =>
      'புதிய கணக்கெடுப்பை உருவாக்க சேர் பொத்தானை அழுத்தவும்';

  @override
  String get survey_createBtn => 'கணக்கெடுப்பை உருவாக்கு';

  @override
  String get survey_recentActivity => 'சமீபத்திய கணக்கெடுப்பு செயல்பாடு';

  @override
  String get survey_comingSoonDesc => 'இந்த அம்சம் விரைவில் வரும்.';

  @override
  String get survey_formTitle => 'வாக்களிக்காதவர் கணக்கெடுப்பு படிவம்';

  @override
  String get survey_voterNameRequired => 'வாக்காளர் பெயர் *';

  @override
  String get survey_mobileRequired => 'மொபைல் எண் *';

  @override
  String get survey_addressRequired => 'முழு முகவரி *';

  @override
  String get survey_politicalPreference => 'அரசியல் விருப்பம்';

  @override
  String get survey_likelyToVote => 'வாக்களிக்கும் வாய்ப்பு';

  @override
  String get survey_issuesConcerns => 'முக்கிய பிரச்சினைகள்/கவலைகள்';

  @override
  String get survey_suggestions => 'பரிந்துரைகள்';

  @override
  String get survey_submitBtn => 'கணக்கெடுப்பைச் சமர்ப்பிக்கவும்';

  @override
  String get survey_partyA => 'கட்சி அ';

  @override
  String get survey_partyB => 'கட்சி ஆ';

  @override
  String get survey_independent => 'சுயேச்சை';

  @override
  String get survey_undecided => 'முடிவெடுக்காதவர்';

  @override
  String get survey_definitely => 'நிச்சயமாக';

  @override
  String get survey_probably => 'பெரும்பாலும்';

  @override
  String get survey_maybe => 'இருக்கலாம்';

  @override
  String get survey_unlikely => 'வாய்ப்பில்லை';

  @override
  String get survey_mockName1 => 'ராஜ் குமார் சர்மா';

  @override
  String get survey_mockName2 => 'சுனிதா தேவி';

  @override
  String get survey_mockName3 => 'அமித் வர்மா';

  @override
  String survey_hoursAgo(String count) {
    return '$count மணி நேரத்திற்கு முன்';
  }

  @override
  String survey_dayAgo(String count) {
    return '$count நாளுக்கு முன்';
  }

  @override
  String survey_daysAgo(String count) {
    return '$count நாட்களுக்கு முன்';
  }

  @override
  String get survey_completedVolunteer => 'தன்னார்வலரால் முடிக்கப்பட்டது';

  @override
  String get survey_completedFieldWorker => 'களப் பணியாளரால் முடிக்கப்பட்டது';

  @override
  String get survey_statusPending => 'நிலுவையில்';

  @override
  String get survey_genericFormTitle => 'கணக்கெடுப்பு படிவம்';

  @override
  String get scanner_imageSelected => 'படம் தேர்ந்தெடுக்கப்பட்டது';

  @override
  String scanner_galleryNote(String path) {
    return 'தேர்ந்தெடுக்கப்பட்ட படம்: $path\n\nகுறிப்பு: கேலரி படங்களுக்கான எழுத்து/க்யூஆர் செயலாக்கம் இன்னும் செயல்படுத்தப்படவில்லை.';
  }

  @override
  String get scanner_scannedData => 'ஸ்கேன் செய்யப்பட்ட தரவு';

  @override
  String get scanner_scanAgain => 'மீண்டும் ஸ்கேன் செய்க';

  @override
  String get scanner_title => 'ஆவண ஸ்கேனர்';

  @override
  String get scanner_placeFrame => 'ஆவணத்தை சட்டத்திற்குள் வைக்கவும்';

  @override
  String get scanner_gallery => 'கேலரி';

  @override
  String get scanner_flash => 'ஃபிளாஷ்';

  @override
  String map_selectedCoords(String lat, String lng) {
    return 'தேர்ந்தெடுக்கப்பட்டது: $lat, $lng';
  }

  @override
  String get map_directions => 'வழிகள்';

  @override
  String map_wardTitle(String ward) {
    return 'வார்டு $ward வரைபடம்';
  }

  @override
  String get map_tapHint =>
      'ஆள்கூறுகள்/இருப்பிட விவரங்களைக் காண வரைபடத்தைத் தட்டவும்.';

  @override
  String get map_traceTools => 'வரைதல் கருவிகள்';

  @override
  String get map_startTracing => 'கைமுறை வரைதலைத் தொடங்கு';

  @override
  String map_pointsPrompt(String count) {
    return 'புள்ளிகளைச் சேர்க்க வரைபடத்தைத் தட்டவும்.\nபுள்ளிகள்: $count';
  }

  @override
  String get map_stopTracing => 'வரைதலை நிறுத்து';

  @override
  String get map_undo => 'செயல்தவிர்';

  @override
  String get map_clear => 'அழி';

  @override
  String group_errorLoadingVoters(String error) {
    return 'வாக்காளர்களை ஏற்றுவதில் பிழை: $error';
  }

  @override
  String get group_allAcNumbers => 'அனைத்து தொகுதி எண்கள்';

  @override
  String group_acNumber(String ac) {
    return 'தொகுதி எண் $ac';
  }

  @override
  String group_totalCategories(String count) {
    return 'மொத்த வகைகள்: $count';
  }

  @override
  String group_rpcError(String error) {
    return 'பிழை: $error\nசூப்பர்பேஸில் ஆர்.பி.சி உள்ளதா என்பதை உறுதிப்படுத்தவும்.';
  }

  @override
  String get group_searchAddress => 'முகவரியைத் தேடுக...';

  @override
  String get group_searchBooth => 'சாவடியைத் தேடுக...';

  @override
  String get group_searchCaste => 'சாதியைத் தேடுக...';

  @override
  String get group_searchEducation => 'கல்வியைத் தேடுக...';

  @override
  String get group_searchHouseNumber => 'வீட்டு எண்ணைத் தேடுக...';

  @override
  String get group_searchLastName => 'கடைசி பெயரைத் தேடுக...';

  @override
  String get group_searchNagar => 'நகரைத் தேடுக...';

  @override
  String get group_searchProfession => 'தொழிலைத் தேடுக...';

  @override
  String get group_searchSociety => 'சொசைட்டியைத் தேடுக...';

  @override
  String get duplicate_noFound => 'நகல் வாக்காளர்கள் எவரும் கிடைக்கவில்லை';

  @override
  String duplicate_relation(String relation) {
    return 'உறவு: $relation';
  }

  @override
  String duplicate_serialPart(String serial, String partNo) {
    return 'வரிசை: $serial | பாகம்: $partNo';
  }

  @override
  String get special_removedSuccess => 'வெற்றிகரமாக நீக்கப்பட்டது';

  @override
  String special_errorRemoving(String error) {
    return 'நீக்குவதில் பிழை: $error';
  }

  @override
  String get special_noFound => 'சிறப்பு வாக்காளர்கள் எவரும் கிடைக்கவில்லை';

  @override
  String get special_voted => 'வாக்களித்தார்';

  @override
  String get special_pending => 'நிலுவையில்';

  @override
  String get special_removeTooltip => 'சிறப்பு நிலையை நீக்கு';

  @override
  String special_serial(String serial) {
    return 'வரிசை: $serial';
  }

  @override
  String special_part(String partNo) {
    return 'பாகம்: $partNo';
  }

  @override
  String special_age(String age) {
    return 'வயது: $age';
  }

  @override
  String special_gender(String gender) {
    return 'பாலினம்: $gender';
  }

  @override
  String special_voting(String status) {
    return 'வாக்களிப்பு: $status';
  }

  @override
  String get about_brandShort => 'கோட்கிராஃப்ட் சொல்யூஷன்ஸ்';

  @override
  String get about_overview => 'மேலோட்டம்';

  @override
  String about_phoneCopied(String phone) {
    return '$phone நகலெடுக்கப்பட்டது';
  }

  @override
  String dashboard_bannerFallback(String number) {
    return 'பதாகை $number';
  }

  @override
  String get dashboard_liveBadge => 'நேரலை';

  @override
  String dashboard_logoutConfirm(String appName) {
    return '$appName இலிருந்து வெளியேற விரும்புகிறீர்களா?';
  }

  @override
  String dashboard_modulesCount(String count) {
    return '$count பிரிவுகள்';
  }

  @override
  String get duplicate_allUnique =>
      'செயலில் உள்ள பட்டியலில் உள்ள அனைத்து வாக்காளர் பதிவுகளும் தனித்துவமானவை.';

  @override
  String duplicate_clustersIdentified(String count) {
    return '$count சாத்தியமான இரட்டைப் பதிவு குழுக்கள் கண்டறியப்பட்டன';
  }

  @override
  String duplicate_entriesCount(String count) {
    return '$count பதிவுகள்';
  }

  @override
  String get duplicate_scanning => 'வாக்காளர் பட்டியல் சரிபார்க்கப்படுகிறது...';

  @override
  String get duplicate_unableToFetch =>
      'இரட்டைப் பதிவு பட்டியலைப் பெற முடியவில்லை';

  @override
  String get familyMemberSlip_subtitle =>
      'குடும்ப வாரியாக டிஜிட்டல் வாக்குச் சீட்டுகளைப் பகிரவும்';

  @override
  String get familyMemberSlip_emptyTitle => 'குடும்பங்கள் எதுவும் இல்லை';

  @override
  String get familyMemberSlip_emptySubtitle =>
      'பட்டியலில் குடும்பக் குழுக்கள் எதுவும் இல்லை.';

  @override
  String get familySlip_subtitle =>
      'வாட்ஸ்அப் வழியாக குடும்பச் சீட்டுகளை நேரடியாக அனுப்பவும்';

  @override
  String get familySlip_emptyTitle => 'குடும்பங்கள் எதுவும் கிடைக்கவில்லை';

  @override
  String get familySlip_emptySubtitle =>
      'இந்தப் பட்டியலில் குடும்பக் குழுக்கள் எதுவும் கிடைக்கவில்லை.';

  @override
  String get familyVoting_subtitle =>
      'குழு வாரியான குடும்ப வாக்காளர் பட்டியல்கள்';

  @override
  String get familyVoting_emptySubtitle =>
      'இந்தப் பட்டியலில் குடும்ப வாக்காளர் குழுக்கள் எதுவும் கிடைக்கவில்லை.';

  @override
  String get familyWise_subtitle =>
      'குடும்பப் பெயர் வாரியாகப் பிரிக்கப்பட்ட குடும்பங்களைப் பார்க்கவும்';

  @override
  String get familyWise_emptyTitle =>
      'குடும்பக் குழுக்கள் எதுவும் கிடைக்கவில்லை';

  @override
  String get familyWise_emptySubtitle =>
      'தற்போதைய வடிகட்டிகளுடன் எந்தக் குடும்பக் குழுவும் பொருந்தவில்லை.';

  @override
  String group_allBoothNumbers(String count) {
    return 'அனைத்து சாவடி எண்களும் ($count)';
  }

  @override
  String group_partBoothNumber(String ac) {
    return 'பகுதி / சாவடி எண் $ac';
  }

  @override
  String group_categoriesCount(String count) {
    return '$count வகைகள்';
  }

  @override
  String get group_loadingCategories => 'வாக்காளர் வகைகள் ஏற்றப்படுகின்றன...';

  @override
  String get group_noMatchingCategories => 'பொருந்தும் வகைகள் எதுவுமில்லை';

  @override
  String get group_noMatchingSubtitle =>
      'உங்கள் தற்போதைய தேடல் அல்லது சாவடி வடிகட்டியுடன் எந்தக் குழுவும் பொருந்தவில்லை.';

  @override
  String get group_tapCategoryHint =>
      'வடிகட்டப்பட்ட வாக்காளர்களைப் பார்க்க எந்த வகையையும் தட்டவும்';

  @override
  String get group_unableToLoadCategories => 'வகைகளை ஏற்ற முடியவில்லை';

  @override
  String group_votersCount(String count) {
    return '$count வாக்காளர்கள்';
  }

  @override
  String get language_englishShort => 'ஆங்';

  @override
  String login_encryptedSession(String appName, String version) {
    return '$appName பதிப்பு $version • பாதுகாக்கப்பட்ட அமர்வு';
  }

  @override
  String get map_boundaryTools => 'வார்டு எல்லைக் கருவிகள்';

  @override
  String map_centerTooltip(String ward) {
    return 'வார்டு $ward-இல் மையப்படுத்தவும்';
  }

  @override
  String map_customCount(String count) {
    return 'தனிப்பயன் ($count)';
  }

  @override
  String map_subtitle(String ward) {
    return 'வார்டு $ward எல்லை மற்றும் ஆயத்தொலைவு வரைபடம்';
  }

  @override
  String get map_tapInspectOrTrace =>
      'ஆயத்தொலைவுகளைக் காண அல்லது தனிப்பயன் பகுதியை வரைய வரைபடத்தைத் தட்டவும்';

  @override
  String map_tapToPlace(String count) {
    return 'புள்ளிகளைச் சேர்க்க வரைபடத்தில் எங்கும் தட்டவும் ($count சேர்க்கப்பட்டது)';
  }

  @override
  String get map_tracingActive => 'கைமுறை வரைதல் செயலில்';

  @override
  String map_wardLabel(String ward) {
    return 'வார்டு $ward';
  }

  @override
  String get notification_allCaughtUp =>
      'அனைத்தும் பார்க்கப்பட்டன — நிலுவை அறிவிப்புகள் இல்லை';

  @override
  String notification_unreadAlerts(String count) {
    return '$count படிக்காத அறிவிப்புகள்';
  }

  @override
  String get query_headerSubtitle =>
      'கருத்துகளை அனுப்பவும் அல்லது அதிகாரப்பூர்வ பதில்களைப் பார்க்கவும்';

  @override
  String get query_headerTitle => 'ஆதரவு மற்றும் கேள்விகள்';

  @override
  String get reports_catAll => 'அனைத்தும்';

  @override
  String get reports_catDemographics => 'மக்கள்தொகை விவரம்';

  @override
  String get reports_catFamily => 'குடும்பம்';

  @override
  String get reports_catLocation => 'இடம்';

  @override
  String get reports_catVoterLists => 'வாக்காளர் பட்டியல்கள்';

  @override
  String get reports_emptySubtitle =>
      'உங்கள் வடிகட்டி அல்லது தேடலுடன் எந்த அறிக்கையும் பொருந்தவில்லை.';

  @override
  String get reports_resetFilters => 'வடிகட்டிகளை மீட்டமை';

  @override
  String get scanner_alignFrame =>
      'சட்டத்திற்குள் வாக்காளர் அட்டை / கியூஆர் குறியீட்டை வைக்கவும்';

  @override
  String get scanner_qrTitle => 'கியூஆர் & அடையாள அட்டை ஸ்கேனர்';

  @override
  String get search_emptySubtitle =>
      'உங்கள் தேடல் அல்லது சாவடி வடிகட்டிகளை மாற்றி முயற்சிக்கவும்.';

  @override
  String get search_subtitle => '௧௫+ வாக்காளர் விவரங்களில் உடனடி வடிகட்டல்';

  @override
  String search_unableToLoad(String error) {
    return 'தேடல் பட்டியலை ஏற்ற முடியவில்லை: $error';
  }

  @override
  String get settings_subtitle => 'கணக்கு, காட்சி மற்றும் செயலி விருப்பங்கள்';

  @override
  String get special_emptySubtitle =>
      'இந்தச் சாவடியில் முன்னுரிமை வாக்காளர்கள் யாரும் குறிக்கப்படவில்லை.';

  @override
  String get special_loadingPriority =>
      'முன்னுரிமை வாக்காளர்கள் ஏற்றப்படுகிறார்கள்...';

  @override
  String special_priorityCount(String count) {
    return '$count முன்னுரிமை வாக்காளர்கள்';
  }

  @override
  String get special_unableToLoad => 'முன்னுரிமைப் பட்டியலை ஏற்ற முடியவில்லை';

  @override
  String get splash_officialPortal => 'அதிகாரப்பூர்வ தேர்தல் மேலாண்மை தளம்';

  @override
  String splash_version(String version) {
    return 'பதிப்பு $version';
  }

  @override
  String get stats_ageSubtitle => 'வயது வாரியான வாக்காளர் எண்ணிக்கை';

  @override
  String get stats_genderSubtitle =>
      'ஆண் மற்றும் பெண் வாக்காளர்களின் சதவீதப் பங்கு';

  @override
  String get stats_subtitle => 'நேரடி வாக்காளர் மக்கள்தொகை பகுப்பாய்வு';

  @override
  String get surveyForm_comingSoon =>
      'இலக்கு வாக்காளர் கணக்கெடுப்பு படிவம் அடுத்த புதுப்பிப்பில் வரும்.';

  @override
  String get surveyForm_subtitle => 'இலக்கு வாக்காளர் கணக்கெடுப்பு செயல்முறை';

  @override
  String get survey_dashboardSubtitle =>
      'களக் கணக்கெடுப்பு கண்காணிப்பு மற்றும் தொடர்பு பதிவுகள்';

  @override
  String get survey_formSubtitle =>
      'வாக்காளர் தொடர்பு மற்றும் கருத்துகளைப் பதிவு செய்யவும்';

  @override
  String get survey_latestSubmissions => 'சமீபத்திய களப் பதிவுகள்';

  @override
  String get survey_nameWiseSubtitle =>
      'பெயர் அடிப்படையிலான களக் கணக்கெடுப்பு விரைவில் வருகிறது.';

  @override
  String get survey_newVoterSurvey => 'புதிய வாக்காளர் கணக்கெடுப்பு';

  @override
  String get survey_pendingReview => 'மதிப்பாய்வு நிலுவையில்';

  @override
  String get survey_societyWiseSubtitle =>
      'குடியிருப்பு சங்க அளவிலான கணக்கெடுப்பு விரைவில் வருகிறது.';

  @override
  String get survey_startDesc =>
      'களத்திலிருந்து நேரடியாக வாக்காளர்களின் விருப்பங்கள், பிரச்சினைகள் மற்றும் பரிந்துரைகளைப் பதிவு செய்யவும்.';

  @override
  String get survey_startTitle => 'களக் கணக்கெடுப்பைத் தொடங்கவும்';

  @override
  String users_authorizedCount(String count) {
    return '$count அங்கீகரிக்கப்பட்டவர்கள்';
  }

  @override
  String users_lastActiveOn(String date) {
    return 'கடைசி செயல்பாடு: $date';
  }

  @override
  String get users_noMatchSubtitle =>
      'உங்கள் தேடலுடன் எந்தப் பயனரும் பொருந்தவில்லை.';

  @override
  String get users_subtitle =>
      'அங்கீகரிக்கப்பட்ட களக் குழு மற்றும் கணக்கெடுப்பு பதிவுகள்';

  @override
  String users_surveyLogsFor(String name) {
    return 'கணக்கெடுப்பு பதிவுகள் • $name';
  }

  @override
  String get voter_profileHeader => 'வாக்காளர் விவரம்';

  @override
  String get voter_residentialAddress => 'குடியிருப்பு முகவரி';

  @override
  String get voter_serialNo => 'வரிசை எண்';

  @override
  String voter_valueCopied(String label, String value) {
    return '$label நகலெடுக்கப்பட்டது: $value';
  }

  @override
  String get common_refresh => 'புதுப்பி';

  @override
  String get desktop_portal => 'டெஸ்க்டாப் தளம்';

  @override
  String get desktop_fieldFamily => 'களம் & குடும்பம்';

  @override
  String get desktop_collapseSidebar => 'பக்கப் பட்டியைச் சுருக்கு';

  @override
  String get desktop_expandSidebar => 'பக்கப் பட்டியை விரி';

  @override
  String get desktop_administrator => 'நிர்வாகி';

  @override
  String desktop_portalSubtitle(String appName, String date) {
    return '$appName தளம் • $date';
  }

  @override
  String get desktop_quickJumpShort => 'விரைவுத் தேடல்...';

  @override
  String get desktop_quickJumpFull =>
      'எந்த அறிக்கை அல்லது பகுதிக்கும் செல்லவும்...';

  @override
  String get desktop_paletteHint =>
      'பகுதி, அறிக்கை அல்லது செயலைத் தட்டச்சு செய்யவும்...';

  @override
  String get desktop_noMatchingModules => 'பொருந்தும் பகுதிகள் இல்லை';

  @override
  String get desktop_catCore => 'முதன்மை';

  @override
  String get desktop_catReports => 'அறிக்கைகள்';

  @override
  String get desktop_catFilter => 'வடிகட்டி';

  @override
  String get desktop_catTools => 'கருவிகள்';

  @override
  String get desktop_catSystem => 'அமைப்பு';

  @override
  String get desktop_refreshStats => 'புள்ளிவிவரத்தைப் புதுப்பி';

  @override
  String get desktop_boothAnalytics => 'சாவடி பகுப்பாய்வு';

  @override
  String get desktop_viewBadge => 'பார்';

  @override
  String get desktop_demographics => 'மக்கள்தொகை';

  @override
  String get desktop_chartsBadge => 'வரைபடம்';

  @override
  String desktop_reportsCount(String count) {
    return '$count அறிக்கைகள்';
  }

  @override
  String get desktop_selectVoterTitle => 'வாக்காளரைத் தேர்ந்தெடுக்கவும்';

  @override
  String get desktop_selectVoterSubtitle =>
      'முழு விவரங்களைக் காண இடதுபுறப் பட்டியலில் உள்ள வாக்காளரைக் கிளிக் செய்யவும்.';

  @override
  String get desktop_electoralDetails => 'தேர்தல் விவரங்கள்';

  @override
  String get desktop_loginTagline =>
      'அதிகாரப்பூர்வ தேர்தல் மற்றும் சாவடி மேலாண்மை டெஸ்க்டாப் தளம்';

  @override
  String get desktop_featLookupTitle => 'உடனடி வாக்காளர் தேடல்';

  @override
  String get desktop_featLookupDesc =>
      'வாக்காளர் பட்டியல்கள், பாகம் எண்கள் மற்றும் சாவடிகளில் தேடுங்கள்.';

  @override
  String get desktop_featAnalyticsTitle => 'மக்கள்தொகை & சாவடி பகுப்பாய்வு';

  @override
  String get desktop_featAnalyticsDesc =>
      'வயது, பாலினம், சாதி மற்றும் முகவரி அடிப்படையிலான பகுப்பாய்வு.';

  @override
  String get desktop_featSyncTitle =>
      'ஒருங்கிணைந்த மொபைல் & டெஸ்க்டாப் ஒத்திசைவு';

  @override
  String get desktop_featSyncDesc =>
      'சூப்பபேஸ் உடன் தடையின்றி ஒத்திசைக்கப்பட்ட ஒரே தளம்.';

  @override
  String desktop_loginFooter(String version) {
    return 'பதிப்பு $version • கிருஷ்ணா கன்சல்டன்ட், புனே';
  }

  @override
  String get settings_toolsTitle => 'உதவி, அறிவிப்புகள் & கருவிகள்';

  @override
  String get settings_notificationsDesc =>
      'சமீபத்திய வாக்காளர் மற்றும் கணக்கெடுப்பு அறிவிப்புகளைப் பார்க்கவும்';

  @override
  String get settings_scannerDesc =>
      'வாக்காளர் அட்டை அல்லது கியூஆர் குறியீட்டை ஸ்கேன் செய்யவும்';

  @override
  String get scanner_desktopNote =>
      'நேரடி கேமரா பார்கோடு ஸ்கேனிங் மொபைல் சாதனங்களில் கிடைக்கிறது. டெஸ்க்டாப்பில் படக் கோப்பைத் தேர்ந்தெடுக்கலாம் அல்லது வாக்காளர் அடையாள எண் மூலம் நேரடியாகத் தேடலாம்.';

  @override
  String get scanner_selectImage => 'படத்தைத் தேர்ந்தெடு';

  @override
  String get scanner_searchById => 'அடையாள எண்ணால் தேடு';

  @override
  String group_allPartBooths(String count) {
    return 'அனைத்து பாகம் / சாவடி எண்கள் ($count)';
  }

  @override
  String group_partBoothItem(String ac) {
    return 'பாகம் / சாவடி $ac';
  }

  @override
  String duplicate_clustersTitle(String count) {
    return '$count நகல் தொகுப்புகள்';
  }

  @override
  String special_votersTitle(String count) {
    return '$count சிறப்பு வாக்காளர்கள்';
  }

  @override
  String get survey_backToSurveys => 'கணக்கெடுப்புகளுக்குத் திரும்பு';

  @override
  String get survey_createFormTitle =>
      'புதிய வாக்காளர் அல்லாதவர் கணக்கெடுப்பு படிவம்';

  @override
  String get survey_newSurveyBtn => 'புதிய கணக்கெடுப்பு';

  @override
  String get survey_profession => 'தொழில்';

  @override
  String get familyWise_moduleTitle => 'குடும்ப வாரியான பகுதி';

  @override
  String get familyWise_comingSoon =>
      'குடும்பக் குழுவாக்கம் மற்றும் பகுப்பாய்வு அடுத்த புதுப்பிப்பில் வரும்.';

  @override
  String get familySlip_generatorTitle => 'குடும்பச் சீட்டு உருவாக்கி';

  @override
  String get familySlip_comingSoon =>
      'அச்சிடக்கூடிய குடும்ப வாக்குச் சீட்டுகள் அடுத்த புதுப்பிப்பில் வரும்.';

  @override
  String get familySlip_subtitleShort =>
      'அச்சிடக்கூடிய குடும்ப வாக்குச் சீட்டுகள்';

  @override
  String get familyVoting_comingSoon =>
      'குடும்ப வாக்களிப்பு நிலை கண்காணிப்பு அடுத்த புதுப்பிப்பில் வரும்.';

  @override
  String get familyVoting_subtitleShort =>
      'குடும்ப வாக்களிப்பு நிலை & தொடர்பு கண்காணிப்பு';

  @override
  String get familyMemberSlip_comingSoon =>
      'உறுப்பினர் வாரியான வாக்குச் சீட்டு உருவாக்கம் அடுத்த புதுப்பிப்பில் வரும்.';

  @override
  String get familyMemberSlip_subtitleShort =>
      'குடும்ப அடிப்படையிலான தனிநபர் வாக்குச் சீட்டுகள்';

  @override
  String get search_ageFrom => 'வயது முதல்';

  @override
  String get search_ageTo => 'வயது வரை';

  @override
  String get search_allGenders => 'அனைத்து பாலினம்';

  @override
  String get common_apply => 'பயன்படுத்து';

  @override
  String get voter_relation => 'உறவினர் பெயர்';

  @override
  String get voter_relationType => 'உறவு வகை';

  @override
  String get voter_relFather => 'தந்தை';

  @override
  String get voter_relHusband => 'கணவர்';

  @override
  String get voter_relMother => 'தாய்';

  @override
  String get voter_relWife => 'மனைவி';

  @override
  String get voter_relOther => 'மற்றவை';

  @override
  String get voter_relGuardian => 'பாதுகாவலர்';

  @override
  String get voter_familyMembers => 'குடும்ப உறுப்பினர்கள்';

  @override
  String get voter_noFamilyMembers =>
      'இந்த வாக்குச்சாவடி/வீட்டில் வேறு குடும்ப உறுப்பினர்கள் இல்லை.';

  @override
  String get voter_relSon => 'மகன்';

  @override
  String get voter_relDaughter => 'மகள்';

  @override
  String get voter_relBrother => 'சகோதரன்';

  @override
  String get voter_relSister => 'சகோதரி';

  @override
  String get voter_relHead => 'குடும்பத் தலைவர்';

  @override
  String get voter_relDaughterInLaw => 'மருமகள்';

  @override
  String get voter_relGrandson => 'பேரன்';

  @override
  String get voter_relGranddaughter => 'பேத்தி';

  @override
  String get voter_relGranddaughterInLaw => 'பேரன் மனைவி';

  @override
  String get voter_relSisterInLaw => 'மைத்துனி';

  @override
  String get voter_relNephew => 'மருமகன்';

  @override
  String get voter_relNiece => 'மருமகள்';

  @override
  String get voter_relGreatGrandson => 'கொள்ளுப் பேரன்';

  @override
  String get voter_relGreatGranddaughter => 'கொள்ளுப் பேத்தி';

  @override
  String get voter_relRelative => 'குடும்பம்';

  @override
  String get voter_acNo => 'தொகுதி எண்';

  @override
  String get voter_birthday => 'பிறந்தநாள்';

  @override
  String get voter_campaignSurveyTitle => 'ஆய்வு மற்றும் பிரச்சார நிலை';

  @override
  String get voter_votingStatus => 'வாக்களிப்பு நிலை';

  @override
  String get voter_visitedBy => 'சந்தித்தவர் / பணியாளர்';

  @override
  String get voter_favourStatus => 'ஆதரவு நிலை';

  @override
  String get voter_surveyStatus => 'ஆய்வு நிலை';

  @override
  String get voter_roleTag => 'பங்கு / பிரிவு';

  @override
  String get voter_specialVoter => 'சிறப்பு வாக்காளர்';

  @override
  String get voter_deceased => 'இறந்தவர்';

  @override
  String get voter_yes => 'ஆம்';

  @override
  String get voter_visited => 'சந்தித்தது';

  @override
  String get voter_notVisited => 'நிலுவையில்';

  @override
  String get voter_editDetails => 'விவரங்களைத் திருத்து';

  @override
  String get voter_updateDetails => 'விவரங்களைப் புதுப்பி';

  @override
  String get voter_editExistingTitle => 'உள்ள விவரங்களைத் திருத்து';

  @override
  String get voter_editExistingSubtitle =>
      'இந்த வாக்காளர் சுயவிவரத்தில் ஏற்கனவே உள்ள தகவலை மாற்றவும்.';

  @override
  String get voter_updateMissingTitle => 'இல்லாத விவரங்களைப் புதுப்பி';

  @override
  String get voter_updateMissingSubtitle =>
      'இந்த வாக்காளர் சுயவிவரத்தில் இன்னும் இல்லாத தகவலை நிரப்பவும்.';

  @override
  String get voter_noExistingEditable =>
      'திருத்தக்கூடிய தற்போதைய விவரங்கள் இல்லை. தகவலைச் சேர்க்க விவரங்களைப் புதுப்பி என்பதைப் பயன்படுத்தவும்.';

  @override
  String get voter_allFieldsFilled =>
      'அனைத்து விவரங்களும் ஏற்கனவே நிரப்பப்பட்டுள்ளன. மாற்ற விவரங்களைத் திருத்து என்பதைப் பயன்படுத்தவும்.';

  @override
  String get voter_fullNameLocal => 'முழுப் பெயர் (வட்டார மொழி)';

  @override
  String get voter_fullNameEng => 'முழுப் பெயர் (ஆங்கிலம்)';

  @override
  String get voter_relationLocal => 'உறவினர் பெயர் (வட்டார மொழி)';

  @override
  String get voter_relationEng => 'உறவினர் பெயர் (ஆங்கிலம்)';

  @override
  String get voter_saveChanges => 'மாற்றங்களைச் சேமி';

  @override
  String get voter_saving => 'சேமிக்கிறது...';

  @override
  String get voter_detailsUpdated => 'வாக்காளர் விவரங்கள் புதுப்பிக்கப்பட்டன';

  @override
  String get team_title => 'என் குழு';

  @override
  String get team_subtitle => 'ஐடி மற்றும் அம்ச அணுகல்';

  @override
  String get team_addMember => 'உறுப்பினர் சேர்';

  @override
  String get team_editMember => 'உறுப்பினர் திருத்து';

  @override
  String get team_deleteMember => 'உறுப்பினர் நீக்கு';

  @override
  String team_deleteConfirm(String name) {
    return '$name ஐ நீக்கவா?';
  }

  @override
  String get team_loginId => 'உள்நுழைவு ஐடி';

  @override
  String get team_loginIdHint => 'எ.கா. booth_01 அல்லது மின்னஞ்சல்';

  @override
  String get team_password => 'கடவுச்சொல்';

  @override
  String get team_newPasswordHint => 'தற்போதையதை வைத்திருக்க காலியாக விடவும்';

  @override
  String get team_role => 'பங்கு';

  @override
  String get team_status => 'நிலை';

  @override
  String get team_active => 'செயலில்';

  @override
  String get team_suspended => 'நிறுத்தப்பட்டது';

  @override
  String get team_fullAccess => 'முழு அணுகல்';

  @override
  String team_selectedFeatures(String count) {
    return '$count அம்சங்கள்';
  }

  @override
  String get team_selectAll => 'அனைத்தும்';

  @override
  String get team_clearAll => 'ஏதுமில்லை';

  @override
  String get team_noMembers => 'குழு உறுப்பினர்கள் இல்லை';

  @override
  String get team_noMembersSubtitle =>
      'ஐடி சேர்த்து அம்சங்களைத் தேர்ந்தெடுக்கவும்.';

  @override
  String get team_credentialsReady => 'கணக்கு உருவாக்கப்பட்டது';

  @override
  String get team_featurePermissions => 'அம்ச அணுகல்';

  @override
  String get special_listTitle => 'சிறப்பு வாக்காளர் பட்டியல்';

  @override
  String get special_addVoter => 'வாக்காளரைச் சேர்';

  @override
  String get special_selectVoterTitle => 'சிறப்பு வாக்காளரைச் சேர்';

  @override
  String get special_addBtn => 'சேர்';

  @override
  String get special_addedSuccess =>
      'வாக்காளர் சிறப்புப் பட்டியலில் சேர்க்கப்பட்டார்';

  @override
  String get special_completed => 'முடிக்கப்பட்டது';

  @override
  String get special_allStatus => 'அனைத்து நிலை';

  @override
  String get special_addToSpecial => 'சிறப்பு வாக்காளர்களில் சேர்';

  @override
  String get special_selectLoaded => 'அனைத்தையும் தேர்ந்தெடு';

  @override
  String special_addSelectedCount(String count) {
    return 'தேர்ந்தெடுத்ததைச் சேர் ($count)';
  }

  @override
  String special_addedMultipleSuccess(String count) {
    return '$count வாக்காளர்கள் சிறப்புப் பட்டியலில் சேர்க்கப்பட்டனர்';
  }

  @override
  String get voter_addToSpecial => 'சிறப்பில் சேர்';

  @override
  String get voter_removeFromSpecial => 'சிறப்பு வாக்காளர்';

  @override
  String get offline_title => 'ஆஃப்லைன் உள்ளூர் தரவுத்தளம்';

  @override
  String get offline_downloadDesc =>
      'தேடல் மற்றும் பட்டியல்களை உடனுக்குடன் உள்ளூரில் இயக்க வாக்காளர்களை ஒருமுறை பதிவிறக்கவும். திருத்தங்கள் மட்டும் சர்வரில் ஒத்திசைக்கப்படும்.';

  @override
  String get offline_downloadBtn => 'ஆஃப்லைன் தரவைப் பதிவிறக்கு';

  @override
  String get offline_redownloadBtn => 'முழு தரவையும் மீண்டும் பதிவிறக்கு';

  @override
  String offline_downloading(String done, String total) {
    return '$done / $total வாக்காளர்கள் பதிவிறக்கப்படுகிறார்கள்...';
  }

  @override
  String offline_ready(String count) {
    return 'ஆஃப்லைன் தயார் ($count வாக்காளர்கள்)';
  }

  @override
  String get offline_syncNow => 'புதுப்பிப்புகளை ஒத்திசை';

  @override
  String get offline_deleteBtn => 'ஆஃப்லைன் தரவை நீக்கு';

  @override
  String offline_pendingEdits(String count) {
    return '$count சர்வர் திருத்தங்கள் நிலுவையில்';
  }

  @override
  String offline_syncSuccess(String pushed, String pulled) {
    return 'ஒத்திசைவு முடிந்தது: $pushed பதிவேற்றம், $pulled புதுப்பிப்பு';
  }

  @override
  String get offline_setupTitle => 'தொகுதி வாக்காளர் தரவைப் பதிவிறக்குக';

  @override
  String get offline_setupSubtitle =>
      'உங்கள் சாதனம் இப்போது 0-நிலையில் உள்ளது. அனைத்து தேடல்கள், பட்டியல்கள் மற்றும் அறிக்கைகளை உள்ளூரில் இயக்க இந்தத் தொகுதியின் தரவுத்தளத்தை ஒருமுறை பதிவிறக்கவும். திருத்தங்கள் மட்டுமே சர்வரில் ஒத்திசைக்கப்படும்.';

  @override
  String get offline_zeroStateBadge => '0 வாக்காளர்கள் · பதிவிறக்கம் தேவை';

  @override
  String get offline_checkingLocal =>
      'உள்ளூர் தரவுத்தளம் சரிபார்க்கப்படுகிறது...';
}
