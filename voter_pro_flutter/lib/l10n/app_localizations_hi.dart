// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'वोटर्स प्रो';

  @override
  String get login_welcome => 'वापसी पर स्वागत है';

  @override
  String get login_subtitle => 'वोटर्स प्रो में जारी रखने के लिए साइन इन करें';

  @override
  String get login_portalSubtitle => 'आधिकारिक प्रशासनिक पोर्टल';

  @override
  String get login_authorizedOnly => 'केवल अधिकृत प्रवेश';

  @override
  String get login_fullName => 'पूरा नाम';

  @override
  String get login_fullNamePlaceholder => 'अपना पूरा नाम दर्ज करें';

  @override
  String get login_nameRequired => 'नाम आवश्यक है';

  @override
  String get login_mobile => 'मोबाइल नंबर';

  @override
  String get login_mobilePlaceholder => 'मोबाइल नंबर दर्ज करें';

  @override
  String get login_mobileRequired => 'मोबाइल नंबर आवश्यक है';

  @override
  String get login_email => 'ईमेल (वैकल्पिक)';

  @override
  String get login_emailPlaceholder => 'ईमेल पता दर्ज करें';

  @override
  String get login_activationKey => 'सक्रियता कुंजी';

  @override
  String get login_activationKeyPlaceholder => 'सक्रियता कुंजी दर्ज करें';

  @override
  String get login_keyRequired => 'सुरक्षा कुंजी आवश्यक है';

  @override
  String get login_submit => 'साइन इन करें';

  @override
  String get login_authenticate => 'सत्यापित करें';

  @override
  String get login_loading => 'साइन इन किया जा रहा है...';

  @override
  String get login_error => 'लॉगिन विफल रहा';

  @override
  String get login_invalidKey =>
      'अमान्य सक्रियता कुंजी। कृपया सही कुंजी दर्ज करें।';

  @override
  String login_copyright(String year) {
    return '© $year वोटर्स प्रो इंटेलिजेंस सिस्टम्स';
  }

  @override
  String get nav_home => 'होम';

  @override
  String get nav_stats => 'आंकड़े';

  @override
  String get nav_users => 'उपयोगकर्ता';

  @override
  String get dashboard_title => 'डैशबोर्ड';

  @override
  String get dashboard_search => 'मतदाता खोजें';

  @override
  String get dashboard_reports => 'रिपोर्ट्स';

  @override
  String get dashboard_statistics => 'आंकड़े';

  @override
  String get dashboard_users => 'उपयोगकर्ता प्रबंधन';

  @override
  String get dashboard_settings => 'सेटिंग्स';

  @override
  String get dashboard_survey => 'सर्वेक्षण';

  @override
  String get dashboard_map => 'वार्ड मैप';

  @override
  String get dashboard_about => 'हमारे बारे में';

  @override
  String get dashboard_query => 'क्वेरी';

  @override
  String get dashboard_boothMgt => 'बूथ प्रबंधन';

  @override
  String get dashboard_boothMgtDesc => 'मतदान स्थिति, लंबित और परिवार सूची';

  @override
  String get dashboard_electionMgt => 'चुनाव प्रबंधन';

  @override
  String get dashboard_electionMgtDesc => 'आवंटन, पक्ष, समस्याएं और संदेश';

  @override
  String get dashboard_logout => 'लॉगआउट';

  @override
  String dashboard_bannerNotFound(String number) {
    return 'बैनर $number नहीं मिला';
  }

  @override
  String get search_title => 'मतदाता खोजें';

  @override
  String get search_placeholder => 'नाम, मतदाता पहचान पत्र से खोजें...';

  @override
  String get search_noResults => 'कोई मतदाता नहीं मिला';

  @override
  String get search_loading => 'खोजा जा रहा है...';

  @override
  String search_showingRecords(String count) {
    return 'दिखाए जा रहे रिकॉर्ड: $count';
  }

  @override
  String get reports_title => 'रिपोर्ट्स';

  @override
  String get reports_subtitle => 'प्रभावी जानकारी और विश्लेषण तैयार करें।';

  @override
  String get reports_searchPlaceholder => 'रिपोर्ट खोजें...';

  @override
  String get reports_noReportsFound => 'कोई रिपोर्ट नहीं मिली।';

  @override
  String get reports_addressWise => 'पता अनुसार';

  @override
  String get reports_casteWise => 'जाति अनुसार';

  @override
  String get reports_familyWise => 'परिवार अनुसार स्लिप';

  @override
  String get reports_lastNameWise => 'उपनाम अनुसार';

  @override
  String get reports_houseNumberWise => 'मकान नंबर अनुसार';

  @override
  String get reports_nagarWise => 'नगर अनुसार';

  @override
  String get reports_societyWise => 'सोसाइटी अनुसार';

  @override
  String get reports_educationWise => 'शिक्षा अनुसार';

  @override
  String get reports_professionWise => 'पेशा अनुसार';

  @override
  String get reports_familySlip => 'परिवार स्लिप';

  @override
  String get reports_familyVoting => 'परिवार मतदान सूची';

  @override
  String get reports_familyMemberSlip => 'परिवार सदस्य स्लिप';

  @override
  String get reports_duplicate => 'डुप्लीकेट मतदाता';

  @override
  String get reports_special => 'विशेष मतदाता';

  @override
  String get settings_title => 'सेटिंग्स';

  @override
  String get settings_language => 'भाषा';

  @override
  String get settings_theme => 'थीम';

  @override
  String get settings_about => 'ऐप के बारे में';

  @override
  String get settings_logout => 'लॉगआउट';

  @override
  String get common_back => 'पीछे';

  @override
  String get common_save => 'सहेजें';

  @override
  String get common_cancel => 'रद्द करें';

  @override
  String get common_delete => 'हटाएं';

  @override
  String get common_edit => 'संपादित करें';

  @override
  String get common_close => 'बंद करें';

  @override
  String get common_ok => 'ठीक है';

  @override
  String get common_done => 'पूर्ण';

  @override
  String get common_select => 'चुनें';

  @override
  String get common_others => 'अन्य';

  @override
  String get common_requiredField => 'यह फ़ील्ड आवश्यक है';

  @override
  String get common_comingSoonInProgress =>
      'जल्द आ रहा है — कार्य प्रगति पर है';

  @override
  String common_errorWithDetails(String error) {
    return 'त्रुटि: $error';
  }

  @override
  String get common_loading => 'लोड हो रहा है...';

  @override
  String get common_error => 'एक त्रुटि हुई';

  @override
  String get common_retry => 'पुनः प्रयास करें';

  @override
  String get common_noData => 'कोई डेटा उपलब्ध नहीं';

  @override
  String get common_export => 'निर्यात करें';

  @override
  String get common_search => 'खोजें';

  @override
  String get common_filter => 'फ़िल्टर';

  @override
  String get common_total => 'कुल';

  @override
  String get gender_male => 'पुरुष';

  @override
  String get gender_female => 'महिला';

  @override
  String get gender_other => 'अन्य';

  @override
  String get voter_id => 'मतदाता पहचान पत्र';

  @override
  String get voter_name => 'नाम';

  @override
  String get voter_age => 'आयु';

  @override
  String voter_ageYears(String age) {
    return '$age वर्ष';
  }

  @override
  String voter_partChip(String partNo) {
    return 'भाग $partNo';
  }

  @override
  String get voter_personalInfo => 'व्यक्तिगत जानकारी';

  @override
  String get voter_detailsTitle => 'मतदाता विवरण';

  @override
  String get voter_gender => 'लिंग';

  @override
  String get voter_address => 'पता';

  @override
  String get voter_mobile => 'मोबाइल';

  @override
  String get voter_caste => 'जाति';

  @override
  String get voter_education => 'शिक्षा';

  @override
  String get voter_profession => 'पेशा';

  @override
  String get voter_partNo => 'भाग संख्या';

  @override
  String get voter_sectionNo => 'अनुभाग संख्या';

  @override
  String get voter_boothAddress => 'बूथ का पता';

  @override
  String get voter_houseNumber => 'मकान नंबर';

  @override
  String get voter_nagar => 'नगर';

  @override
  String get voter_society => 'सोसाइटी';

  @override
  String get language_english => 'English';

  @override
  String get language_hindi => 'हिंदी';

  @override
  String get language_marathi => 'मराठी';

  @override
  String get language_tamil => 'தமிழ்';

  @override
  String get reports_nameWise => 'नाम अनुसार';

  @override
  String get reports_alphabetical => 'वर्णानुक्रम';

  @override
  String get reports_boothWise => 'बूथ अनुसार';

  @override
  String get reports_ageWise => 'आयु अनुसार';

  @override
  String get reports_mobileWise => 'मोबाइल नंबर अनुसार';

  @override
  String get reports_favourWise => 'पक्ष अनुसार';

  @override
  String get reports_deadVoters => 'मृत मतदाता';

  @override
  String get reports_birthday => 'जन्मदिन';

  @override
  String get reports_nonVoters => 'गैर-मतदाता';

  @override
  String get reports_visited => 'सर्वेक्षण पूर्ण';

  @override
  String get reports_partyWorker => 'पार्टी कार्यकर्ता';

  @override
  String get greeting_morning => 'सुप्रभात,';

  @override
  String get greeting_afternoon => 'शुभ दोपहर,';

  @override
  String get greeting_evening => 'शुभ संध्या,';

  @override
  String get dashboard_totalVoters => 'कुल मतदाता';

  @override
  String get dashboard_votedToday => 'आज मतदान किया';

  @override
  String get dashboard_adminActions => 'प्रशासनिक कार्य';

  @override
  String get dashboard_adminActionsDesc =>
      'अपने मतदाता डेटा का कुशलतापूर्वक प्रबंधन करें';

  @override
  String get dashboard_reportsDesc => 'सभी रिपोर्ट्स';

  @override
  String get dashboard_searchDesc => 'नाम/पहचान पत्र से खोजें';

  @override
  String get dashboard_usersDesc => 'उपयोगकर्ता प्रबंधन';

  @override
  String get dashboard_statisticsDesc => 'आंकड़े देखें';

  @override
  String get dashboard_surveyDesc => 'सर्वेक्षण करें';

  @override
  String get dashboard_queryDesc => 'कस्टम प्रश्न';

  @override
  String get dashboard_aboutDesc => 'ऐप की जानकारी';

  @override
  String get dashboard_mapDesc => 'नक्शे पर देखें';

  @override
  String get dashboard_officialUser => 'आधिकारिक उपयोगकर्ता';

  @override
  String get stats_exportComingSoon => 'निर्यात सुविधा जल्द आ रही है';

  @override
  String get stats_rpcErrorText =>
      'आंकड़े लोड करने में त्रुटि। कृपया पुनः प्रयास करें।';

  @override
  String get stats_totalBooths => 'कुल बूथ';

  @override
  String get stats_tabAge => 'आयु';

  @override
  String get stats_tabGender => 'लिंग';

  @override
  String get stats_tabCounters => 'काउंटर';

  @override
  String get stats_noAgeData => 'कोई आयु डेटा उपलब्ध नहीं है';

  @override
  String get stats_ageDistribution => 'आयु वितरण';

  @override
  String get stats_years => 'वर्ष';

  @override
  String get stats_noGenderData => 'कोई लिंग डेटा उपलब्ध नहीं है';

  @override
  String get stats_genderDistribution => 'लिंग वितरण';

  @override
  String get stats_comingSoonTitle => 'जल्द आ रहा है';

  @override
  String get stats_comingSoonDesc =>
      'उन्नत विश्लेषण अगले अपडेट में उपलब्ध होंगे।';

  @override
  String get users_error =>
      'उपयोगकर्ताओं को लोड करने में त्रुटि। कृपया पुनः प्रयास करें।';

  @override
  String get users_permissionsTitle => 'उपयोगकर्ता अनुमतियां';

  @override
  String get users_unknownUser => 'अज्ञात उपयोगकर्ता';

  @override
  String get users_availablePermissions => 'उपलब्ध अनुमतियां';

  @override
  String get users_permDashboard => 'डैशबोर्ड एक्सेस';

  @override
  String get users_permReport => 'रिपोर्ट निर्माण';

  @override
  String get users_permUserMgmt => 'उपयोगकर्ता प्रबंधन';

  @override
  String get users_permSurvey => 'सर्वेक्षण निर्माण';

  @override
  String get users_permExport => 'डेटा निर्यात';

  @override
  String get users_permSettings => 'सेटिंग्स एक्सेस';

  @override
  String get users_permissionsSaved => 'अनुमतियां सफलतापूर्वक सहेजी गईं';

  @override
  String get users_searchPlaceholder => 'उपयोगकर्ताओं को खोजें...';

  @override
  String get users_noUsersFound => 'कोई उपयोगकर्ता नहीं मिला';

  @override
  String get users_unknown => 'अज्ञात';

  @override
  String get users_notProvided => 'प्रदान नहीं किया गया';

  @override
  String get users_statusActive => 'सक्रिय';

  @override
  String get users_email => 'ईमेल';

  @override
  String get users_lastLogin => 'अंतिम लॉगिन';

  @override
  String get users_btnAccess => 'एक्सेस';

  @override
  String get users_btnActivity => 'गतिविधि';

  @override
  String get settings_savedSuccessfully => 'सेटिंग्स सफलतापूर्वक सहेजी गईं';

  @override
  String get settings_tabGeneral => 'सामान्य';

  @override
  String get settings_tabNotifications => 'सूचनाएं';

  @override
  String get settings_tabSecurity => 'सुरक्षा';

  @override
  String get settings_tabData => 'डेटा';

  @override
  String get settings_generalTitle => 'सामान्य सेटिंग्स';

  @override
  String get settings_appNameField => 'ऐप का नाम';

  @override
  String get settings_appNameValue => 'मतदाता प्रबंधन प्रणाली';

  @override
  String get settings_orgField => 'संगठन';

  @override
  String get settings_orgValue => 'राजनीतिक दल संगठन';

  @override
  String get settings_themeLight => 'लाइट थीम';

  @override
  String get settings_themeDark => 'डार्क थीम';

  @override
  String get settings_themeSystem => 'सिस्टम डिफ़ॉल्ट';

  @override
  String get settings_notifTitle => 'सूचनाएं';

  @override
  String get settings_notifPush => 'पुश सूचनाएं';

  @override
  String get settings_notifPushDesc => 'डिवाइस पर पुश अलर्ट प्राप्त करें';

  @override
  String get settings_notifEmail => 'ईमेल सूचनाएं';

  @override
  String get settings_notifEmailDesc =>
      'दैनिक और साप्ताहिक सारांश प्राप्त करें';

  @override
  String get settings_notifSms => 'एसएमएस सूचनाएं';

  @override
  String get settings_notifSmsDesc =>
      'एसएमएस के माध्यम से महत्वपूर्ण अलर्ट प्राप्त करें';

  @override
  String get settings_notifSurvey => 'सर्वेक्षण अनुस्मारक';

  @override
  String get settings_notifSurveyDesc =>
      'लंबित सर्वेक्षणों के बारे में सूचना प्राप्त करें';

  @override
  String get settings_securityTitle => 'सुरक्षा';

  @override
  String get settings_secAutoLogout => 'ऑटो लॉगआउट';

  @override
  String get settings_secAutoLogoutDesc =>
      'निष्क्रियता के बाद स्वतः लॉगआउट करें';

  @override
  String get settings_secLogoutTime => 'ऑटो लॉगआउट समय';

  @override
  String get settings_time15m => '१५ मिनट';

  @override
  String get settings_time30m => '३० मिनट';

  @override
  String get settings_time1h => '१ घंटा';

  @override
  String get settings_time2h => '२ घंटे';

  @override
  String get settings_sec2FA => 'दो-कारक प्रमाणीकरण';

  @override
  String get settings_sec2FADesc => 'लॉगिन के लिए ओटीपी आवश्यक है';

  @override
  String get settings_secBiometric => 'बायोमेट्रिक प्रमाणीकरण';

  @override
  String get settings_secBiometricDesc =>
      'फ़िंगरप्रिंट/फ़ेस आईडी का उपयोग करें';

  @override
  String get settings_dataTitle => 'डेटा और बैकअप';

  @override
  String get settings_dataAutoBackup => 'ऑटो बैकअप';

  @override
  String get settings_dataAutoBackupDesc =>
      'क्लाउड में डेटा का स्वतः बैकअप लें';

  @override
  String get settings_dataBackupFreq => 'बैकअप आवृत्ति';

  @override
  String get settings_freqHourly => 'प्रति घंटा';

  @override
  String get settings_freqDaily => 'दैनिक';

  @override
  String get settings_freqWeekly => 'साप्ताहिक';

  @override
  String get settings_freqMonthly => 'मासिक';

  @override
  String get settings_dataRetention => 'डेटा प्रतिधारण (दिन)';

  @override
  String get settings_dataExportFormat => 'डिफ़ॉल्ट निर्यात प्रारूप';

  @override
  String get settings_formatExcel => 'एक्सेल (.xlsx)';

  @override
  String get settings_formatCsv => 'सीएसवी';

  @override
  String get settings_formatPdf => 'पीडीएफ';

  @override
  String get settings_formatJson => 'जेएसओएन';

  @override
  String get settings_dataSyncing => 'क्लाउड के साथ डेटा सिंक हो रहा है...';

  @override
  String get settings_dataSyncBtn => 'क्लाउड से सिंक करें';

  @override
  String get notification_title => 'सूचनाएं';

  @override
  String get notification_markAsRead => 'सभी को पढ़ा हुआ मानें';

  @override
  String get notification_markAsReadSuccess =>
      'सभी सूचनाओं को पढ़ा हुआ मान लिया गया है';

  @override
  String get notification_noNotifications => 'अभी कोई सूचना नहीं है';

  @override
  String get notification_type_info => 'सूचना';

  @override
  String get notification_type_success => 'सफलता';

  @override
  String get notification_type_warning => 'चेतावनी';

  @override
  String get notification_type_event => 'आयोजन';

  @override
  String get notification_ago_m => 'मि. पहले';

  @override
  String get notification_ago_h => 'घं. पहले';

  @override
  String get notification_ago_d => 'दि. पहले';

  @override
  String get notification_item1Title => 'नया मतदाता जोड़ा गया';

  @override
  String notification_item1Msg(String ward) {
    return 'वार्ड $ward में एक नया मतदाता पंजीकृत किया गया है।';
  }

  @override
  String get notification_item2Title => 'सर्वेक्षण पूर्ण हुआ';

  @override
  String notification_item2Msg(String booth) {
    return 'बूथ $booth के लिए बूथ-स्तरीय सर्वेक्षण अब पूरा हो गया है।';
  }

  @override
  String get notification_item3Title => 'सिस्टम अपडेट';

  @override
  String notification_item3Msg(String version) {
    return 'एप्लिकेशन संस्करण $version अब डाउनलोड के लिए उपलब्ध है।';
  }

  @override
  String get notification_item4Title => 'बैठक अनुस्मारक';

  @override
  String notification_item4Msg(String time) {
    return 'कल $time बजे पार्टी कार्यकर्ताओं की बैठक निर्धारित है।';
  }

  @override
  String get notification_time10Am => 'सुबह १०';

  @override
  String get about_companyName => 'कोडक्राफ्ट सॉल्यूशंस';

  @override
  String about_experienceBadge(String years) {
    return '$years+ वर्षों का अनुभव';
  }

  @override
  String about_description(String years, String candidates) {
    return 'कोडक्राफ्ट सॉल्यूशंस में, हम वास्तविक समस्याओं को हल करने और व्यावसायिक विकास को गति देने के लिए स्केलेबल वेब, मोबाइल, एआई और एंटरप्राइज़ सॉफ्टवेयर बनाते हैं।\n\n$years+ वर्षों की इंजीनियरिंग दक्षता के साथ, हमारी ६-चरणीय डिलीवरी प्रक्रिया डिस्कवर → प्लान → डिज़ाइन → डेवलप → डिप्लॉय → सपोर्ट तक फैली हुई है।\n\nमुख्य मूल्य: सरलता • गुणवत्ता • सहयोग • स्वामित्व • प्रभाव';
  }

  @override
  String get about_softwareTitle => 'उत्पाद और समाधान';

  @override
  String get about_softwareIntro =>
      'कोडक्राफ्ट सॉल्यूशंस नागरिक, चुनावी, एआई और एंटरप्राइज़ संचालन के लिए स्केलेबल स्वामित्व वाले उत्पाद डिज़ाइन और वितरित करता है:';

  @override
  String get about_software1 =>
      'कृष्णनीति — पॉलिटिकल मैनेजमेंट प्लेटफॉर्म (वेब / क्लाउड)';

  @override
  String get about_software2 =>
      'वोटर कनेक्ट प्रो — चुनाव प्रबंधन ऐप (एंड्रॉइड / आईओएस)';

  @override
  String get about_software3 =>
      'बिल्डविज़न एआई — ३डी / एआर / वीआर कंस्ट्रक्शन टेक';

  @override
  String get about_software4 => 'लेजरओएस — क्लाउड बिज़नेस मैनेजमेंट और ईआरपी';

  @override
  String get about_servicesTitle => 'हमारी सेवाएं';

  @override
  String get about_servicesDesc =>
      'सॉफ्टवेयर इंजीनियरिंग, सिस्टम आर्किटेक्चर और यूआई/यूएक्स डिज़ाइन से लेकर कस्टम वेब व मोबाइल ऐप्स, एआई और ऑटोमेशन समाधान, और क्लाउड डिप्लॉयमेंट तथा २४/७ सपोर्ट तक— हम एक ही छत के नीचे संपूर्ण डिजिटल नवाचार प्रदान करते हैं।';

  @override
  String get about_contactUs => 'संपर्क करें';

  @override
  String get about_office => 'पुणे मुख्यालय';

  @override
  String get about_officeAddress =>
      'विनायक, फ्लैट नं. १/१३, ग्राउंड फ्लोर, प्रभात रोड लेन नं. १०, संजीवन आयुर्वेद के पास, डेक्कन, पुणे ४११००४, महाराष्ट्र';

  @override
  String about_copyright(String year) {
    return '© $year कोडक्राफ्ट सॉल्यूशंस। सर्वाधिकार सुरक्षित।';
  }

  @override
  String get query_userNotSynced =>
      'उपयोगकर्ता अभी डेटाबेस से सिंक नहीं हुआ है।';

  @override
  String query_errorFetching(String error) {
    return 'क्वेरी लाने में त्रुटि: $error';
  }

  @override
  String get query_fillRequired => 'कृपया सभी आवश्यक फ़ील्ड भरें';

  @override
  String get query_submitSuccess => 'क्वेरी सफलतापूर्वक सबमिट हो गई!';

  @override
  String query_errorSubmitting(String error) {
    return 'क्वेरी सबमिट करने में त्रुटि: $error';
  }

  @override
  String get query_submitTab => 'क्वेरी सबमिट करें';

  @override
  String get query_myQueriesTab => 'मेरी क्वेरीज़';

  @override
  String get query_submitNewTitle => 'नई क्वेरी सबमिट करें';

  @override
  String get query_titleLabel => 'क्वेरी शीर्षक';

  @override
  String get query_titleHint => 'अपनी क्वेरी के लिए संक्षिप्त शीर्षक लिखें';

  @override
  String get query_categoryLabel => 'श्रेणी';

  @override
  String get query_priorityLabel => 'प्राथमिकता';

  @override
  String get query_descriptionLabel => 'विस्तृत विवरण';

  @override
  String get query_descriptionHint =>
      'कृपया अपनी क्वेरी का विस्तार से वर्णन करें...';

  @override
  String get query_submitting => 'सबमिट हो रहा है...';

  @override
  String get query_noQueriesFound => 'कोई क्वेरी नहीं मिली';

  @override
  String get query_noQueriesDesc => 'आपने अभी तक कोई क्वेरी सबमिट नहीं की है।';

  @override
  String get query_submitFirst => 'पहली क्वेरी सबमिट करें';

  @override
  String get query_noTitle => 'कोई शीर्षक नहीं';

  @override
  String get query_generalCategory => 'सामान्य';

  @override
  String get query_officialResponse => 'आधिकारिक प्रतिक्रिया';

  @override
  String get query_catBug => 'त्रुटि';

  @override
  String get query_catFeature => 'विशेषता';

  @override
  String get query_catEnhancement => 'सुधार';

  @override
  String get query_catSupport => 'सहायता';

  @override
  String get query_prioLow => 'कम';

  @override
  String get query_prioMedium => 'मध्यम';

  @override
  String get query_prioHigh => 'उच्च';

  @override
  String get query_prioCritical => 'अत्यावश्यक';

  @override
  String get query_statusUnderReview => 'समीक्षाधीन';

  @override
  String get query_statusInProgress => 'प्रगति पर';

  @override
  String get query_statusCompleted => 'पूर्ण';

  @override
  String get survey_submitSuccess => 'सर्वेक्षण सफलतापूर्वक सबमिट हो गया!';

  @override
  String get survey_newBtn => 'नया';

  @override
  String get survey_tabNonVoter => 'गैर-मतदाता';

  @override
  String get survey_tabNameWise => 'नाम अनुसार';

  @override
  String get survey_tabSocietyWise => 'सोसाइटी अनुसार';

  @override
  String get survey_nameWiseTitle => 'नाम अनुसार सर्वेक्षण';

  @override
  String get survey_societyWiseTitle => 'सोसाइटी अनुसार सर्वेक्षण';

  @override
  String get survey_noSurveys => 'कोई सर्वेक्षण उपलब्ध नहीं है';

  @override
  String get survey_noSurveysDesc =>
      'नया सर्वेक्षण बनाने के लिए जोड़ें बटन पर क्लिक करें';

  @override
  String get survey_createBtn => 'सर्वेक्षण बनाएं';

  @override
  String get survey_recentActivity => 'हालिया सर्वेक्षण गतिविधि';

  @override
  String get survey_comingSoonDesc => 'यह सुविधा जल्द आ रही है।';

  @override
  String get survey_formTitle => 'गैर-मतदाता सर्वेक्षण फ़ॉर्म';

  @override
  String get survey_voterNameRequired => 'मतदाता का नाम *';

  @override
  String get survey_mobileRequired => 'मोबाइल नंबर *';

  @override
  String get survey_addressRequired => 'पूरा पता *';

  @override
  String get survey_politicalPreference => 'राजनीतिक प्राथमिकता';

  @override
  String get survey_likelyToVote => 'मतदान की संभावना';

  @override
  String get survey_issuesConcerns => 'मुख्य मुद्दे/चिंताएं';

  @override
  String get survey_suggestions => 'सुझाव';

  @override
  String get survey_submitBtn => 'सर्वेक्षण सबमिट करें';

  @override
  String get survey_partyA => 'पार्टी अ';

  @override
  String get survey_partyB => 'पार्टी ब';

  @override
  String get survey_independent => 'निर्दलीय';

  @override
  String get survey_undecided => 'अनिश्चित';

  @override
  String get survey_definitely => 'निश्चित रूप से';

  @override
  String get survey_probably => 'संभवतः';

  @override
  String get survey_maybe => 'शायद';

  @override
  String get survey_unlikely => 'असंभव';

  @override
  String get survey_mockName1 => 'राज कुमार शर्मा';

  @override
  String get survey_mockName2 => 'सुनीता देवी';

  @override
  String get survey_mockName3 => 'अमित वर्मा';

  @override
  String survey_hoursAgo(String count) {
    return '$count घंटे पहले';
  }

  @override
  String survey_dayAgo(String count) {
    return '$count दिन पहले';
  }

  @override
  String survey_daysAgo(String count) {
    return '$count दिन पहले';
  }

  @override
  String get survey_completedVolunteer => 'स्वयंसेवक द्वारा पूर्ण';

  @override
  String get survey_completedFieldWorker => 'क्षेत्रीय कार्यकर्ता द्वारा पूर्ण';

  @override
  String get survey_statusPending => 'लंबित';

  @override
  String get survey_genericFormTitle => 'सर्वेक्षण फ़ॉर्म';

  @override
  String get scanner_imageSelected => 'छवि चुनी गई';

  @override
  String scanner_galleryNote(String path) {
    return 'चयनित छवि: $path\n\nनोट: गैलरी छवियों के लिए ओसीआर/क्यूआर प्रोसेसिंग अभी लागू नहीं है।';
  }

  @override
  String get scanner_scannedData => 'स्कैन किया गया डेटा';

  @override
  String get scanner_scanAgain => 'फिर से स्कैन करें';

  @override
  String get scanner_title => 'दस्तावेज़ स्कैनर';

  @override
  String get scanner_placeFrame => 'दस्तावेज़ को फ्रेम के अंदर रखें';

  @override
  String get scanner_gallery => 'गैलरी';

  @override
  String get scanner_flash => 'फ़्लैश';

  @override
  String map_selectedCoords(String lat, String lng) {
    return 'चयनित: $lat, $lng';
  }

  @override
  String get map_directions => 'दिशा-निर्देश';

  @override
  String map_wardTitle(String ward) {
    return 'वार्ड $ward मानचित्र';
  }

  @override
  String get map_tapHint =>
      'निर्देशांक/स्थान विवरण देखने के लिए मानचित्र पर टैप करें।';

  @override
  String get map_traceTools => 'ट्रेस उपकरण';

  @override
  String get map_startTracing => 'मैनुअल ट्रेसिंग शुरू करें';

  @override
  String map_pointsPrompt(String count) {
    return 'बिंदु जोड़ने के लिए मानचित्र पर क्लिक करें।\nबिंदु: $count';
  }

  @override
  String get map_stopTracing => 'ट्रेसिंग रोकें';

  @override
  String get map_undo => 'पूर्ववत करें';

  @override
  String get map_clear => 'साफ़ करें';

  @override
  String group_errorLoadingVoters(String error) {
    return 'मतदाताओं को लोड करने में त्रुटि: $error';
  }

  @override
  String get group_allAcNumbers => 'सभी विधानसभा संख्याएं';

  @override
  String group_acNumber(String ac) {
    return 'विधानसभा संख्या $ac';
  }

  @override
  String group_totalCategories(String count) {
    return 'कुल श्रेणियां: $count';
  }

  @override
  String group_rpcError(String error) {
    return 'त्रुटि: $error\nसुनिश्चित करें कि सुपरबेस में आरपीसी मौजूद है।';
  }

  @override
  String get group_searchAddress => 'पता खोजें...';

  @override
  String get group_searchBooth => 'बूथ खोजें...';

  @override
  String get group_searchCaste => 'जाति खोजें...';

  @override
  String get group_searchEducation => 'शिक्षा खोजें...';

  @override
  String get group_searchHouseNumber => 'मकान नंबर खोजें...';

  @override
  String get group_searchLastName => 'उपनाम खोजें...';

  @override
  String get group_searchNagar => 'नगर खोजें...';

  @override
  String get group_searchProfession => 'पेशा खोजें...';

  @override
  String get group_searchSociety => 'सोसाइटी खोजें...';

  @override
  String get duplicate_noFound => 'कोई डुप्लीकेट मतदाता नहीं मिला';

  @override
  String duplicate_relation(String relation) {
    return 'संबंध: $relation';
  }

  @override
  String duplicate_serialPart(String serial, String partNo) {
    return 'क्रमांक: $serial | भाग: $partNo';
  }

  @override
  String get special_removedSuccess => 'सफलतापूर्वक हटाया गया';

  @override
  String special_errorRemoving(String error) {
    return 'हटाने में त्रुटि: $error';
  }

  @override
  String get special_noFound => 'कोई विशेष मतदाता नहीं मिला';

  @override
  String get special_voted => 'मतदान हुआ';

  @override
  String get special_pending => 'लंबित';

  @override
  String get special_removeTooltip => 'विशेष स्थिति हटाएं';

  @override
  String special_serial(String serial) {
    return 'क्रमांक: $serial';
  }

  @override
  String special_part(String partNo) {
    return 'भाग: $partNo';
  }

  @override
  String special_age(String age) {
    return 'आयु: $age';
  }

  @override
  String special_gender(String gender) {
    return 'लिंग: $gender';
  }

  @override
  String special_voting(String status) {
    return 'मतदान: $status';
  }

  @override
  String get about_brandShort => 'कोडक्राफ्ट सॉल्यूशंस';

  @override
  String get about_overview => 'संक्षिप्त परिचय';

  @override
  String about_phoneCopied(String phone) {
    return '$phone कॉपी किया गया';
  }

  @override
  String dashboard_bannerFallback(String number) {
    return 'बैनर $number';
  }

  @override
  String get dashboard_liveBadge => 'लाइव';

  @override
  String dashboard_logoutConfirm(String appName) {
    return 'क्या आप वाकई $appName से लॉग आउट करना चाहते हैं?';
  }

  @override
  String dashboard_modulesCount(String count) {
    return '$count मॉड्यूल';
  }

  @override
  String get duplicate_allUnique =>
      'सक्रिय निर्देशिका में सभी मतदाता रिकॉर्ड अद्वितीय हैं।';

  @override
  String duplicate_clustersIdentified(String count) {
    return '$count संभावित दोहरे समूह पहचाने गए';
  }

  @override
  String duplicate_entriesCount(String count) {
    return '$count प्रविष्टियाँ';
  }

  @override
  String get duplicate_scanning => 'मतदाता निर्देशिका स्कैन हो रही है...';

  @override
  String get duplicate_unableToFetch => 'दोहरी सूची लोड करने में असमर्थ';

  @override
  String get familyMemberSlip_subtitle =>
      'परिवार के अनुसार डिजिटल मतदान पर्ची साझा करें';

  @override
  String get familyMemberSlip_emptyTitle => 'कोई परिवार उपलब्ध नहीं';

  @override
  String get familyMemberSlip_emptySubtitle =>
      'निर्देशिका में कोई परिवार समूह लोड नहीं है।';

  @override
  String get familySlip_subtitle =>
      'व्हाट्सएप के माध्यम से सीधे परिवार की पर्ची भेजें';

  @override
  String get familySlip_emptyTitle => 'कोई परिवार नहीं मिला';

  @override
  String get familySlip_emptySubtitle =>
      'इस निर्देशिका में कोई परिवार समूह नहीं मिला।';

  @override
  String get familyVoting_subtitle => 'समूह-वार पारिवारिक मतदान सूची';

  @override
  String get familyVoting_emptySubtitle =>
      'इस निर्देशिका में कोई पारिवारिक मतदान समूह नहीं मिला।';

  @override
  String get familyWise_subtitle => 'उपनाम के अनुसार समूहीकृत परिवार देखें';

  @override
  String get familyWise_emptyTitle => 'कोई परिवार समूह नहीं मिला';

  @override
  String get familyWise_emptySubtitle =>
      'वर्तमान फ़िल्टर से कोई परिवार समूह मेल नहीं खाता।';

  @override
  String group_allBoothNumbers(String count) {
    return 'सभी बूथ नंबर ($count)';
  }

  @override
  String group_partBoothNumber(String ac) {
    return 'भाग / बूथ क्र. $ac';
  }

  @override
  String group_categoriesCount(String count) {
    return '$count श्रेणियाँ';
  }

  @override
  String get group_loadingCategories => 'मतदाता श्रेणियाँ लोड हो रही हैं...';

  @override
  String get group_noMatchingCategories => 'कोई मेल खाती श्रेणी नहीं';

  @override
  String get group_noMatchingSubtitle =>
      'आपकी वर्तमान खोज या बूथ फ़िल्टर से कोई समूह मेल नहीं खाता।';

  @override
  String get group_tapCategoryHint =>
      'फ़िल्टर किए गए मतदाताओं को देखने के लिए किसी श्रेणी पर टैप करें';

  @override
  String get group_unableToLoadCategories => 'श्रेणियाँ लोड करने में असमर्थ';

  @override
  String group_votersCount(String count) {
    return '$count मतदाता';
  }

  @override
  String get language_englishShort => 'अं';

  @override
  String login_encryptedSession(String appName, String version) {
    return '$appName सं.$version • एन्क्रिप्टेड सत्र';
  }

  @override
  String get map_boundaryTools => 'वार्ड सीमा उपकरण';

  @override
  String map_centerTooltip(String ward) {
    return 'वार्ड $ward पर केंद्रित करें';
  }

  @override
  String map_customCount(String count) {
    return 'कस्टम ($count)';
  }

  @override
  String map_subtitle(String ward) {
    return 'वार्ड $ward सीमा और निर्देशांक ट्रेसिंग';
  }

  @override
  String get map_tapInspectOrTrace =>
      'निर्देशांक देखने या कस्टम क्षेत्र बनाने के लिए मानचित्र पर टैप करें';

  @override
  String map_tapToPlace(String count) {
    return 'बिंदु जोड़ने के लिए मानचित्र पर कहीं भी टैप करें ($count जोड़े गए)';
  }

  @override
  String get map_tracingActive => 'मैनुअल ट्रेसिंग सक्रिय';

  @override
  String map_wardLabel(String ward) {
    return 'वार्ड $ward';
  }

  @override
  String get notification_allCaughtUp =>
      'सब पढ़ लिया गया — कोई लंबित सूचना नहीं';

  @override
  String notification_unreadAlerts(String count) {
    return '$count अपठित सूचनाएँ';
  }

  @override
  String get query_headerSubtitle =>
      'प्रतिक्रिया भेजें या आधिकारिक उत्तर ट्रैक करें';

  @override
  String get query_headerTitle => 'सहायता और प्रश्न';

  @override
  String get reports_catAll => 'सभी';

  @override
  String get reports_catDemographics => 'जनसांख्यिकी';

  @override
  String get reports_catFamily => 'परिवार';

  @override
  String get reports_catLocation => 'स्थान';

  @override
  String get reports_catVoterLists => 'मतदाता सूचियाँ';

  @override
  String get reports_emptySubtitle =>
      'आपके चयनित फ़िल्टर या खोज से कोई रिपोर्ट मेल नहीं खाती।';

  @override
  String get reports_resetFilters => 'फ़िल्टर रीसेट करें';

  @override
  String get scanner_alignFrame =>
      'फ्रेम के अंदर वोटर आईडी / क्यूआर कोड संरेखित करें';

  @override
  String get scanner_qrTitle => 'क्यूआर और पहचान पत्र स्कैनर';

  @override
  String get search_emptySubtitle =>
      'अपनी खोज या बूथ फ़िल्टर को बदलकर पुनः प्रयास करें।';

  @override
  String get search_subtitle => '१५+ मतदाता विवरणों में त्वरित खोज';

  @override
  String search_unableToLoad(String error) {
    return 'खोज निर्देशिका लोड करने में असमर्थ: $error';
  }

  @override
  String get settings_subtitle => 'खाता, प्रदर्शन और ऐप प्राथमिकताएँ';

  @override
  String get special_emptySubtitle =>
      'इस बूथ में कोई भी मतदाता प्राथमिकता के रूप में चिह्नित नहीं है।';

  @override
  String get special_loadingPriority => 'प्राथमिकता मतदाता लोड हो रहे हैं...';

  @override
  String special_priorityCount(String count) {
    return '$count प्राथमिकता मतदाता';
  }

  @override
  String get special_unableToLoad => 'प्राथमिकता सूची लोड करने में असमर्थ';

  @override
  String get splash_officialPortal => 'आधिकारिक निर्वाचन प्रबंधन पोर्टल';

  @override
  String splash_version(String version) {
    return 'संस्करण $version';
  }

  @override
  String get stats_ageSubtitle => 'आयु वर्ग के अनुसार मतदाता संख्या';

  @override
  String get stats_genderSubtitle =>
      'पुरुष और महिला मतदाताओं का प्रतिशत विभाजन';

  @override
  String get stats_subtitle => 'मतदाताओं का वास्तविक समय जनसांख्यिकीय विश्लेषण';

  @override
  String get surveyForm_comingSoon =>
      'लक्षित बैच मतदाता सर्वेक्षण फ़ॉर्म अगले अपडेट में उपलब्ध होगा।';

  @override
  String get surveyForm_subtitle => 'लक्षित मतदाता सर्वेक्षण कार्यप्रवाह';

  @override
  String get survey_dashboardSubtitle =>
      'क्षेत्रीय सर्वेक्षण ट्रैकिंग और संपर्क लॉग';

  @override
  String get survey_formSubtitle => 'मतदाता संपर्क और प्रतिक्रिया दर्ज करें';

  @override
  String get survey_latestSubmissions => 'नवीनतम क्षेत्रीय प्रविष्टियाँ';

  @override
  String get survey_nameWiseSubtitle =>
      'नाम-आधारित क्षेत्रीय सर्वेक्षण कार्यप्रवाह शीघ्र आ रहा है।';

  @override
  String get survey_newVoterSurvey => 'नया मतदाता सर्वेक्षण';

  @override
  String get survey_pendingReview => 'समीक्षा लंबित';

  @override
  String get survey_societyWiseSubtitle =>
      'सोसायटी-स्तरीय सर्वेक्षण कार्यप्रवाह शीघ्र आ रहा है।';

  @override
  String get survey_startDesc =>
      'सीधे क्षेत्र से मतदाताओं की प्राथमिकताएँ, समस्याएँ और सुझाव दर्ज करें।';

  @override
  String get survey_startTitle => 'क्षेत्रीय सर्वेक्षण शुरू करें';

  @override
  String users_authorizedCount(String count) {
    return '$count अधिकृत';
  }

  @override
  String users_lastActiveOn(String date) {
    return 'अंतिम सक्रियता: $date';
  }

  @override
  String get users_noMatchSubtitle =>
      'आपकी खोज से कोई उपयोगकर्ता मेल नहीं खाता।';

  @override
  String get users_subtitle => 'अधिकृत क्षेत्रीय टीम और सर्वेक्षण लॉग';

  @override
  String users_surveyLogsFor(String name) {
    return 'सर्वेक्षण लॉग • $name';
  }

  @override
  String get voter_profileHeader => 'मतदाता प्रोफ़ाइल';

  @override
  String get voter_residentialAddress => 'निवासी पता';

  @override
  String get voter_serialNo => 'क्रम संख्या';

  @override
  String voter_valueCopied(String label, String value) {
    return '$label कॉपी किया गया: $value';
  }

  @override
  String get common_refresh => 'रिफ्रेश';

  @override
  String get desktop_portal => 'डेस्कटॉप पोर्टल';

  @override
  String get desktop_fieldFamily => 'फ़ील्ड और परिवार';

  @override
  String get desktop_collapseSidebar => 'साइडबार संक्षिप्त करें';

  @override
  String get desktop_expandSidebar => 'साइडबार विस्तृत करें';

  @override
  String get desktop_administrator => 'प्रशासक';

  @override
  String desktop_portalSubtitle(String appName, String date) {
    return '$appName पोर्टल • $date';
  }

  @override
  String get desktop_quickJumpShort => 'त्वरित खोज...';

  @override
  String get desktop_quickJumpFull => 'किसी भी रिपोर्ट या मॉड्यूल पर जाएँ...';

  @override
  String get desktop_paletteHint => 'मॉड्यूल, रिपोर्ट या कार्य लिखें...';

  @override
  String get desktop_noMatchingModules => 'कोई मेल खाने वाला मॉड्यूल नहीं';

  @override
  String get desktop_catCore => 'मुख्य';

  @override
  String get desktop_catReports => 'रिपोर्ट्स';

  @override
  String get desktop_catFilter => 'फ़िल्टर';

  @override
  String get desktop_catTools => 'उपकरण';

  @override
  String get desktop_catSystem => 'सिस्टम';

  @override
  String get desktop_refreshStats => 'आँकड़े रिफ्रेश करें';

  @override
  String get desktop_boothAnalytics => 'बूथ विश्लेषण';

  @override
  String get desktop_viewBadge => 'देखें';

  @override
  String get desktop_demographics => 'जनसांख्यिकी';

  @override
  String get desktop_chartsBadge => 'चार्ट';

  @override
  String desktop_reportsCount(String count) {
    return '$count रिपोर्ट्स';
  }

  @override
  String get desktop_selectVoterTitle => 'मतदाता चुनें';

  @override
  String get desktop_selectVoterSubtitle =>
      'पूर्ण विवरण देखने के लिए बाईं ओर की सूची से किसी मतदाता पर क्लिक करें।';

  @override
  String get desktop_electoralDetails => 'निर्वाचन विवरण';

  @override
  String get desktop_loginTagline =>
      'आधिकारिक निर्वाचन और बूथ प्रबंधन डेस्कटॉप पोर्टल';

  @override
  String get desktop_featLookupTitle => 'त्वरित मतदाता खोज';

  @override
  String get desktop_featLookupDesc =>
      'मतदाता सूचियों, भाग संख्याओं और बूथों में तुरंत खोजें।';

  @override
  String get desktop_featAnalyticsTitle => 'जनसांख्यिकीय और बूथ विश्लेषण';

  @override
  String get desktop_featAnalyticsDesc =>
      'आयु, लिंग, जाति और पते का विस्तृत विश्लेषण।';

  @override
  String get desktop_featSyncTitle => 'एकीकृत मोबाइल और डेस्कटॉप सिंक';

  @override
  String get desktop_featSyncDesc =>
      'सुपबेस के साथ सहजता से सिंक किया गया एकीकृत कोडबेस।';

  @override
  String desktop_loginFooter(String version) {
    return 'संस्करण $version • कृष्णा कन्सल्टंट, पुणे';
  }

  @override
  String get settings_toolsTitle => 'सहायता, सूचनाएँ और उपकरण';

  @override
  String get settings_notificationsDesc =>
      'हाल के मतदाता और सर्वेक्षण अलर्ट देखें';

  @override
  String get settings_scannerDesc => 'वोटर आईडी या क्यूआर कोड स्कैन करें';

  @override
  String get scanner_desktopNote =>
      'लाइव कैमरा बारकोड स्कैनिंग मोबाइल उपकरणों पर उपलब्ध है। डेस्कटॉप पर आप इमेज फ़ाइल चुन सकते हैं या वोटर आईडी से सीधे मतदाता खोज सकते हैं।';

  @override
  String get scanner_selectImage => 'इमेज चुनें';

  @override
  String get scanner_searchById => 'आईडी से खोजें';

  @override
  String group_allPartBooths(String count) {
    return 'सभी भाग / बूथ संख्याएँ ($count)';
  }

  @override
  String group_partBoothItem(String ac) {
    return 'भाग / बूथ $ac';
  }

  @override
  String duplicate_clustersTitle(String count) {
    return '$count संभावित डुप्लीकेट समूह';
  }

  @override
  String special_votersTitle(String count) {
    return '$count विशेष मतदाता';
  }

  @override
  String get survey_backToSurveys => 'सर्वेक्षण पर वापस जाएँ';

  @override
  String get survey_createFormTitle => 'नया गैर-मतदाता सर्वेक्षण फ़ॉर्म';

  @override
  String get survey_newSurveyBtn => 'नया सर्वेक्षण';

  @override
  String get survey_profession => 'व्यवसाय';

  @override
  String get familyWise_moduleTitle => 'परिवारवार मॉड्यूल';

  @override
  String get familyWise_comingSoon =>
      'परिवार समूहीकरण और विश्लेषण अगले अपडेट में उपलब्ध होगा।';

  @override
  String get familySlip_generatorTitle => 'परिवार पर्ची जनरेटर';

  @override
  String get familySlip_comingSoon =>
      'प्रिंट करने योग्य परिवार मतदान पर्चियाँ अगले अपडेट में उपलब्ध होंगी।';

  @override
  String get familySlip_subtitleShort =>
      'प्रिंट करने योग्य परिवार मतदान पर्चियाँ';

  @override
  String get familyVoting_comingSoon =>
      'परिवार मतदान स्थिति ट्रैकिंग अगले अपडेट में उपलब्ध होगी।';

  @override
  String get familyVoting_subtitleShort =>
      'परिवार मतदान स्थिति और संपर्क ट्रैकिंग';

  @override
  String get familyMemberSlip_comingSoon =>
      'सदस्य-स्तरीय मतदान पर्ची निर्माण अगले अपडेट में उपलब्ध होगा।';

  @override
  String get familyMemberSlip_subtitleShort =>
      'परिवार के अनुसार व्यक्तिगत पर्चियाँ';

  @override
  String get search_ageFrom => 'आयु से';

  @override
  String get search_ageTo => 'आयु तक';

  @override
  String get search_allGenders => 'सभी लिंग';

  @override
  String get common_apply => 'लागू करें';

  @override
  String get voter_relation => 'संबंधित नाम';

  @override
  String get voter_relationType => 'संबंध प्रकार';

  @override
  String get voter_relFather => 'पिता';

  @override
  String get voter_relHusband => 'पति';

  @override
  String get voter_relMother => 'माता';

  @override
  String get voter_relWife => 'पत्नी';

  @override
  String get voter_relOther => 'अन्य';

  @override
  String get voter_relGuardian => 'अभिभावक';

  @override
  String get voter_familyMembers => 'परिवार के सदस्य';

  @override
  String get voter_noFamilyMembers =>
      'इस बूथ/घर में अन्य परिवार के सदस्य नहीं मिले।';

  @override
  String get voter_relSon => 'पुत्र';

  @override
  String get voter_relDaughter => 'पुत्री';

  @override
  String get voter_relBrother => 'भाई';

  @override
  String get voter_relSister => 'बहन';

  @override
  String get voter_relHead => 'मुखिया';

  @override
  String get voter_relDaughterInLaw => 'बहू';

  @override
  String get voter_relGrandson => 'पोता';

  @override
  String get voter_relGranddaughter => 'पोती';

  @override
  String get voter_relGranddaughterInLaw => 'पोते की बहू';

  @override
  String get voter_relSisterInLaw => 'भाभी';

  @override
  String get voter_relNephew => 'भतीजा';

  @override
  String get voter_relNiece => 'भतीजी';

  @override
  String get voter_relGreatGrandson => 'परपोता';

  @override
  String get voter_relGreatGranddaughter => 'परपोती';

  @override
  String get voter_relRelative => 'परिवार';

  @override
  String get voter_acNo => 'विधानसभा क्र.';

  @override
  String get voter_birthday => 'जन्मदिन';

  @override
  String get voter_campaignSurveyTitle => 'सर्वेक्षण और अभियान स्थिति';

  @override
  String get voter_votingStatus => 'मतदान स्थिति';

  @override
  String get voter_visitedBy => 'भेंटकर्ता / कार्यकर्ता';

  @override
  String get voter_favourStatus => 'समर्थन स्थिति';

  @override
  String get voter_surveyStatus => 'सर्वेक्षण स्थिति';

  @override
  String get voter_roleTag => 'भूमिका / विंग टैग';

  @override
  String get voter_specialVoter => 'विशेष मतदाता';

  @override
  String get voter_deceased => 'मृत';

  @override
  String get voter_yes => 'हाँ';

  @override
  String get voter_visited => 'भेंट की गई';

  @override
  String get voter_notVisited => 'लंबित';

  @override
  String get voter_editDetails => 'विवरण संपादित करें';

  @override
  String get voter_updateDetails => 'विवरण अपडेट करें';

  @override
  String get voter_editExistingTitle => 'मौजूदा विवरण संपादित करें';

  @override
  String get voter_editExistingSubtitle =>
      'इस मतदाता प्रोफ़ाइल पर पहले से उपलब्ध जानकारी बदलें।';

  @override
  String get voter_updateMissingTitle => 'अधूरा विवरण अपडेट करें';

  @override
  String get voter_updateMissingSubtitle =>
      'वह जानकारी जोड़ें जो अभी इस मतदाता प्रोफ़ाइल पर उपलब्ध नहीं है।';

  @override
  String get voter_noExistingEditable =>
      'कोई मौजूदा संपादन योग्य फ़ील्ड नहीं मिला। जानकारी जोड़ने के लिए विवरण अपडेट करें का उपयोग करें।';

  @override
  String get voter_allFieldsFilled =>
      'सभी फ़ील्ड पहले से भरे हुए हैं। बदलाव के लिए विवरण संपादित करें का उपयोग करें।';

  @override
  String get voter_fullNameLocal => 'पूरा नाम (क्षेत्रीय)';

  @override
  String get voter_fullNameEng => 'पूरा नाम (अंग्रेज़ी)';

  @override
  String get voter_relationLocal => 'संबंधित नाम (क्षेत्रीय)';

  @override
  String get voter_relationEng => 'संबंधित नाम (अंग्रेज़ी)';

  @override
  String get voter_saveChanges => 'परिवर्तन सहेजें';

  @override
  String get voter_saving => 'सहेजा जा रहा है...';

  @override
  String get voter_detailsUpdated => 'मतदाता विवरण अपडेट हो गया';

  @override
  String get team_title => 'मेरी टीम';

  @override
  String get team_subtitle => 'आईडी व फ़ीचर एक्सेस प्रबंधित करें';

  @override
  String get team_addMember => 'सदस्य जोड़ें';

  @override
  String get team_editMember => 'सदस्य संपादित करें';

  @override
  String get team_deleteMember => 'सदस्य हटाएं';

  @override
  String team_deleteConfirm(String name) {
    return 'क्या $name को हटाएं?';
  }

  @override
  String get team_loginId => 'लॉगिन आईडी';

  @override
  String get team_loginIdHint => 'जैसे booth_01 या ईमेल';

  @override
  String get team_password => 'पासवर्ड';

  @override
  String get team_newPasswordHint => 'मौजूदा रखने हेतु खाली छोड़ें';

  @override
  String get team_role => 'भूमिका';

  @override
  String get team_status => 'स्थिति';

  @override
  String get team_active => 'सक्रिय';

  @override
  String get team_suspended => 'निलंबित';

  @override
  String get team_fullAccess => 'पूर्ण एक्सेस';

  @override
  String team_selectedFeatures(String count) {
    return '$count सुविधाएं';
  }

  @override
  String get team_selectAll => 'सभी';

  @override
  String get team_clearAll => 'कोई नहीं';

  @override
  String get team_noMembers => 'कोई टीम सदस्य नहीं';

  @override
  String get team_noMembersSubtitle => 'आईडी जोड़ें और सुविधाएं चुनें।';

  @override
  String get team_credentialsReady => 'खाता तैयार है';

  @override
  String get team_featurePermissions => 'फ़ीचर एक्सेस';

  @override
  String get special_listTitle => 'विशेष मतदाता सूची';

  @override
  String get special_addVoter => 'मतदाता जोड़ें';

  @override
  String get special_selectVoterTitle => 'विशेष मतदाता जोड़ें';

  @override
  String get special_addBtn => 'जोड़ें';

  @override
  String get special_addedSuccess => 'मतदाता विशेष सूची में जोड़ा गया';

  @override
  String get special_completed => 'पूर्ण';

  @override
  String get special_allStatus => 'सभी स्थिति';

  @override
  String get special_addToSpecial => 'विशेष मतदाताओं में जोड़ें';

  @override
  String get special_selectLoaded => 'सभी चुनें';

  @override
  String special_addSelectedCount(String count) {
    return 'चयनित जोड़ें ($count)';
  }

  @override
  String special_addedMultipleSuccess(String count) {
    return '$count मतदाता विशेष सूची में जोड़े गए';
  }

  @override
  String get voter_addToSpecial => 'विशेष में जोड़ें';

  @override
  String get voter_removeFromSpecial => 'विशेष मतदाता';

  @override
  String get offline_title => 'ऑफ़लाइन लोकल डेटाबेस';

  @override
  String get offline_downloadDesc =>
      'खोज और सूचियां मिलीसेकंड में लोकल चलाने के लिए एक बार मतदाता डाउनलोड करें। केवल बदलाव सर्वर पर सिंक होते हैं।';

  @override
  String get offline_downloadBtn => 'ऑफ़लाइन डेटा डाउनलोड करें';

  @override
  String get offline_redownloadBtn => 'पूरा डेटा फिर डाउनलोड करें';

  @override
  String offline_downloading(String done, String total) {
    return '$done / $total मतदाता डाउनलोड हो रहे हैं...';
  }

  @override
  String offline_ready(String count) {
    return 'ऑफ़लाइन तैयार ($count मतदाता)';
  }

  @override
  String get offline_syncNow => 'अपडेट सिंक करें';

  @override
  String get offline_deleteBtn => 'ऑफ़लाइन डेटा हटाएं';

  @override
  String offline_pendingEdits(String count) {
    return '$count सर्वर अपडेट बाकी';
  }

  @override
  String offline_syncSuccess(String pushed, String pulled) {
    return 'सिंक पूर्ण: $pushed अपलोड, $pulled अपडेट';
  }

  @override
  String get offline_setupTitle => 'क्षेत्र का मतदाता डेटा डाउनलोड करें';

  @override
  String get offline_setupSubtitle =>
      'ऐप अभी 0-स्थिति में है। सभी खोज, सूचियां और रिपोर्ट लोकल चलाने के लिए इस क्षेत्र का मतदाता डेटाबेस एक बार डाउनलोड करें। केवल बदलाव सर्वर पर सिंक होंगे।';

  @override
  String get offline_zeroStateBadge => '0 मतदाता लोड · डाउनलोड आवश्यक';

  @override
  String get offline_checkingLocal => 'लोकल डेटाबेस जांचा जा रहा है...';
}
