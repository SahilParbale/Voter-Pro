// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Marathi (`mr`).
class AppLocalizationsMr extends AppLocalizations {
  AppLocalizationsMr([String locale = 'mr']) : super(locale);

  @override
  String get appName => 'वोटर्स प्रो';

  @override
  String get login_welcome => 'पुन्हा स्वागत आहे';

  @override
  String get login_subtitle => 'वोटर्स प्रो मध्ये सुरू ठेवण्यासाठी साइन इन करा';

  @override
  String get login_portalSubtitle => 'अधिकृत प्रशासकीय पोर्टल';

  @override
  String get login_authorizedOnly => 'केवळ अधिकृत प्रवेश';

  @override
  String get login_fullName => 'पूर्ण नाव';

  @override
  String get login_fullNamePlaceholder => 'तुमचे पूर्ण नाव प्रविष्ट करा';

  @override
  String get login_nameRequired => 'नाव आवश्यक आहे';

  @override
  String get login_mobile => 'मोबाइल नंबर';

  @override
  String get login_mobilePlaceholder => 'मोबाइल नंबर प्रविष्ट करा';

  @override
  String get login_mobileRequired => 'मोबाइल नंबर आवश्यक आहे';

  @override
  String get login_email => 'ईमेल (वैकल्पिक)';

  @override
  String get login_emailPlaceholder => 'ईमेल पत्ता प्रविष्ट करा';

  @override
  String get login_activationKey => 'सक्रियता की';

  @override
  String get login_activationKeyPlaceholder => 'सक्रियता की प्रविष्ट करा';

  @override
  String get login_keyRequired => 'सुरक्षा की आवश्यक आहे';

  @override
  String get login_submit => 'साइन इन';

  @override
  String get login_authenticate => 'प्रमाणीकरण करा';

  @override
  String get login_loading => 'साइन इन होत आहे...';

  @override
  String get login_error => 'लॉगिन अयशस्वी';

  @override
  String get login_invalidKey =>
      'अमान्य सक्रियता की. कृपया योग्य की प्रविष्ट करा.';

  @override
  String login_copyright(String year) {
    return '© $year वोटर्स प्रो इंटेलिजन्स सिस्टीम्स';
  }

  @override
  String get nav_home => 'मुख्यपृष्ठ';

  @override
  String get nav_stats => 'आकडेवारी';

  @override
  String get nav_users => 'वापरकर्ते';

  @override
  String get dashboard_title => 'डॅशबोर्ड';

  @override
  String get dashboard_search => 'मतदार शोधा';

  @override
  String get dashboard_reports => 'अहवाल';

  @override
  String get dashboard_statistics => 'आकडेवारी';

  @override
  String get dashboard_users => 'वापरकर्ता व्यवस्थापन';

  @override
  String get dashboard_settings => 'सेटिंग्ज';

  @override
  String get dashboard_survey => 'सर्वेक्षण';

  @override
  String get dashboard_map => 'वॉर्ड नकाशा';

  @override
  String get dashboard_about => 'आमच्याबद्दल';

  @override
  String get dashboard_query => 'प्रश्न';

  @override
  String get dashboard_boothMgt => 'बूथ व्यवस्थापन';

  @override
  String get dashboard_boothMgtDesc => 'मतदान स्थिती, प्रलंबित आणि कुटुंब यादी';

  @override
  String get dashboard_electionMgt => 'निवडणूक व्यवस्थापन';

  @override
  String get dashboard_electionMgtDesc => 'वाटप, कल, प्रभाग समस्या आणि संदेश';

  @override
  String get dashboard_logout => 'बाहेर पडा';

  @override
  String dashboard_bannerNotFound(String number) {
    return 'बॅनर $number आढळला नाही';
  }

  @override
  String get search_title => 'मतदार शोधा';

  @override
  String get search_placeholder => 'नाव, मतदार ओळखपत्राने शोधा...';

  @override
  String get search_noResults => 'कोणतेही मतदार आढळले नाहीत';

  @override
  String get search_loading => 'शोधत आहे...';

  @override
  String search_showingRecords(String count) {
    return 'दाखवत असलेल्या नोंदी: $count';
  }

  @override
  String get reports_title => 'अहवाल';

  @override
  String get reports_subtitle => 'सखोल माहिती आणि विश्लेषण तयार करा.';

  @override
  String get reports_searchPlaceholder => 'अहवाल शोधा...';

  @override
  String get reports_noReportsFound => 'कोणतेही अहवाल आढळले नाहीत.';

  @override
  String get reports_addressWise => 'पत्त्यानुसार';

  @override
  String get reports_casteWise => 'जातीनुसार';

  @override
  String get reports_familyWise => 'कुटुंबानुसार स्लिप';

  @override
  String get reports_lastNameWise => 'आडनावानुसार';

  @override
  String get reports_houseNumberWise => 'घर क्रमांकानुसार';

  @override
  String get reports_nagarWise => 'नगरानुसार';

  @override
  String get reports_societyWise => 'सोसायटीनुसार';

  @override
  String get reports_educationWise => 'शिक्षणानुसार';

  @override
  String get reports_professionWise => 'व्यवसायानुसार';

  @override
  String get reports_familySlip => 'कुटुंब स्लिप';

  @override
  String get reports_familyVoting => 'कुटुंब मतदान यादी';

  @override
  String get reports_familyMemberSlip => 'कुटुंब सदस्य स्लिप';

  @override
  String get reports_duplicate => 'डुप्लिकेट मतदार';

  @override
  String get reports_special => 'विशेष मतदार';

  @override
  String get settings_title => 'सेटिंग्ज';

  @override
  String get settings_language => 'भाषा';

  @override
  String get settings_theme => 'थीम';

  @override
  String get settings_about => 'अ‍ॅपबद्दल';

  @override
  String get settings_logout => 'बाहेर पडा';

  @override
  String get common_back => 'मागे';

  @override
  String get common_save => 'जतन करा';

  @override
  String get common_cancel => 'रद्द करा';

  @override
  String get common_delete => 'हटवा';

  @override
  String get common_edit => 'संपादित करा';

  @override
  String get common_close => 'बंद करा';

  @override
  String get common_ok => 'ठीक आहे';

  @override
  String get common_done => 'पूर्ण झाले';

  @override
  String get common_select => 'निवडा';

  @override
  String get common_others => 'इतर';

  @override
  String get common_requiredField => 'हे क्षेत्र आवश्यक आहे';

  @override
  String get common_comingSoonInProgress => 'लवकरच येत आहे — काम सुरू आहे';

  @override
  String common_errorWithDetails(String error) {
    return 'त्रुटी: $error';
  }

  @override
  String get common_loading => 'लोड होत आहे...';

  @override
  String get common_error => 'त्रुटी आली';

  @override
  String get common_retry => 'पुनः प्रयत्न करा';

  @override
  String get common_noData => 'डेटा उपलब्ध नाही';

  @override
  String get common_export => 'निर्यात';

  @override
  String get common_search => 'शोधा';

  @override
  String get common_filter => 'फिल्टर';

  @override
  String get common_total => 'एकूण';

  @override
  String get gender_male => 'पुरुष';

  @override
  String get gender_female => 'महिला';

  @override
  String get gender_other => 'इतर';

  @override
  String get voter_id => 'मतदार ओळखपत्र';

  @override
  String get voter_name => 'नाव';

  @override
  String get voter_age => 'वय';

  @override
  String voter_ageYears(String age) {
    return '$age वर्षे';
  }

  @override
  String voter_partChip(String partNo) {
    return 'भाग $partNo';
  }

  @override
  String get voter_personalInfo => 'वैयक्तिक माहिती';

  @override
  String get voter_detailsTitle => 'मतदार तपशील';

  @override
  String get voter_gender => 'लिंग';

  @override
  String get voter_address => 'पत्ता';

  @override
  String get voter_mobile => 'मोबाइल';

  @override
  String get voter_caste => 'जात';

  @override
  String get voter_education => 'शिक्षण';

  @override
  String get voter_profession => 'व्यवसाय';

  @override
  String get voter_partNo => 'भाग क्र.';

  @override
  String get voter_sectionNo => 'विभाग क्र.';

  @override
  String get voter_boothAddress => 'बूथ पत्ता';

  @override
  String get voter_houseNumber => 'घर क्रमांक';

  @override
  String get voter_nagar => 'नगर';

  @override
  String get voter_society => 'सोसायटी';

  @override
  String get language_english => 'English';

  @override
  String get language_hindi => 'हिंदी';

  @override
  String get language_marathi => 'मराठी';

  @override
  String get language_tamil => 'தமிழ்';

  @override
  String get reports_nameWise => 'नाव निहाय';

  @override
  String get reports_alphabetical => 'वर्णक्रमानुसार';

  @override
  String get reports_boothWise => 'बूथ निहाय';

  @override
  String get reports_ageWise => 'वयानुसार';

  @override
  String get reports_mobileWise => 'मोबाईल नंबर निहाय';

  @override
  String get reports_favourWise => 'पसंती निहाय';

  @override
  String get reports_deadVoters => 'मृत मतदार';

  @override
  String get reports_birthday => 'वाढदिवस';

  @override
  String get reports_nonVoters => 'मतदान न करणारे';

  @override
  String get reports_visited => 'भेट दिलेले';

  @override
  String get reports_partyWorker => 'पक्ष कार्यकर्ता';

  @override
  String get greeting_morning => 'शुभ प्रभात,';

  @override
  String get greeting_afternoon => 'शुभ दुपार,';

  @override
  String get greeting_evening => 'शुभ संध्याकाळ,';

  @override
  String get dashboard_totalVoters => 'एकूण मतदार';

  @override
  String get dashboard_votedToday => 'आज मतदान केले';

  @override
  String get dashboard_adminActions => 'प्रशासकीय कृती';

  @override
  String get dashboard_adminActionsDesc =>
      'तुमचा मतदार डेटा कार्यक्षमतेने व्यवस्थापित करा';

  @override
  String get dashboard_reportsDesc => 'सर्व अहवाल';

  @override
  String get dashboard_searchDesc => 'नाव/आयडी द्वारे शोधा';

  @override
  String get dashboard_usersDesc => 'वापरकर्ते व्यवस्थापित करा';

  @override
  String get dashboard_statisticsDesc => 'आकडेवारी पहा';

  @override
  String get dashboard_surveyDesc => 'सर्वेक्षण करा';

  @override
  String get dashboard_queryDesc => 'सानुकूल प्रश्न';

  @override
  String get dashboard_aboutDesc => 'अ‍ॅप माहिती';

  @override
  String get dashboard_mapDesc => 'नकाशावर पहा';

  @override
  String get dashboard_officialUser => 'अधिकृत वापरकर्ता';

  @override
  String get stats_exportComingSoon => 'निर्यात सुविधा लवकरच येत आहे';

  @override
  String get stats_rpcErrorText =>
      'आकडेवारी लोड करताना त्रुटी. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get stats_totalBooths => 'एकूण बूथ';

  @override
  String get stats_tabAge => 'वय';

  @override
  String get stats_tabGender => 'लिंग';

  @override
  String get stats_tabCounters => 'काउंटर';

  @override
  String get stats_noAgeData => 'वयाचा डेटा उपलब्ध नाही';

  @override
  String get stats_ageDistribution => 'वय वितरण';

  @override
  String get stats_years => 'वर्षे';

  @override
  String get stats_noGenderData => 'लिंग डेटा उपलब्ध नाही';

  @override
  String get stats_genderDistribution => 'लिंग वितरण';

  @override
  String get stats_comingSoonTitle => 'लवकरच येत आहे';

  @override
  String get stats_comingSoonDesc =>
      'पुढील अपडेटमध्ये प्रगत विश्लेषण उपलब्ध होतील.';

  @override
  String get users_error =>
      'वापरकर्ते लोड करताना त्रुटी. कृपया पुन्हा प्रयत्न करा.';

  @override
  String get users_permissionsTitle => 'वापरकर्ता परवानग्या';

  @override
  String get users_unknownUser => 'अज्ञात वापरकर्ता';

  @override
  String get users_availablePermissions => 'उपलब्ध परवानग्या';

  @override
  String get users_permDashboard => 'डॅशबोर्ड प्रवेश';

  @override
  String get users_permReport => 'अहवाल निर्मिती';

  @override
  String get users_permUserMgmt => 'वापरकर्ता व्यवस्थापन';

  @override
  String get users_permSurvey => 'सर्वेक्षण निर्मिती';

  @override
  String get users_permExport => 'डेटा निर्यात';

  @override
  String get users_permSettings => 'सेटिंग्ज प्रवेश';

  @override
  String get users_permissionsSaved => 'परवानग्या यशस्वीरित्या जतन केल्या';

  @override
  String get users_searchPlaceholder => 'वापरकर्ते शोधा...';

  @override
  String get users_noUsersFound => 'कोणतेही वापरकर्ते आढळले नाहीत';

  @override
  String get users_unknown => 'अज्ञात';

  @override
  String get users_notProvided => 'प्रदान केलेले नाही';

  @override
  String get users_statusActive => 'सक्रिय';

  @override
  String get users_email => 'ईमेल';

  @override
  String get users_lastLogin => 'शेवटचे लॉगिन';

  @override
  String get users_btnAccess => 'प्रवेश';

  @override
  String get users_btnActivity => 'क्रियाकलाप';

  @override
  String get settings_savedSuccessfully => 'सेटिंग्ज यशस्वीरित्या जतन केल्या';

  @override
  String get settings_tabGeneral => 'सामान्य';

  @override
  String get settings_tabNotifications => 'अधिसूचना';

  @override
  String get settings_tabSecurity => 'सुरक्षा';

  @override
  String get settings_tabData => 'डेटा';

  @override
  String get settings_generalTitle => 'सामान्य सेटिंग्ज';

  @override
  String get settings_appNameField => 'अ‍ॅपचे नाव';

  @override
  String get settings_appNameValue => 'मतदार व्यवस्थापन प्रणाली';

  @override
  String get settings_orgField => 'संस्था';

  @override
  String get settings_orgValue => 'राजकीय पक्ष संस्था';

  @override
  String get settings_themeLight => 'लाइट थीम';

  @override
  String get settings_themeDark => 'डार्क थीम';

  @override
  String get settings_themeSystem => 'सिस्टम डीफॉल्ट';

  @override
  String get settings_notifTitle => 'अधिसूचना';

  @override
  String get settings_notifPush => 'पुश अधिसूचना';

  @override
  String get settings_notifPushDesc => 'डिव्हाइसवर पुश सूचना प्राप्त करा';

  @override
  String get settings_notifEmail => 'ईमेल अधिसूचना';

  @override
  String get settings_notifEmailDesc =>
      'दैनिक आणि साप्ताहिक सारांश प्राप्त करा';

  @override
  String get settings_notifSms => 'एसएमएस अधिसूचना';

  @override
  String get settings_notifSmsDesc => 'एसएमएसद्वारे गंभीर सूचना प्राप्त करा';

  @override
  String get settings_notifSurvey => 'सर्वेक्षण स्मरणपत्रे';

  @override
  String get settings_notifSurveyDesc =>
      'प्रलंबित सर्वेक्षणांबद्दल सूचना प्राप्त करा';

  @override
  String get settings_securityTitle => 'सुरक्षा';

  @override
  String get settings_secAutoLogout => 'ऑटो लॉगआउट';

  @override
  String get settings_secAutoLogoutDesc =>
      'निष्क्रियतेनंतर स्वयंचलितपणे लॉग आउट करा';

  @override
  String get settings_secLogoutTime => 'ऑटो लॉगआउट वेळ';

  @override
  String get settings_time15m => '१५ मिनिटे';

  @override
  String get settings_time30m => '३० मिनिटे';

  @override
  String get settings_time1h => '१ तास';

  @override
  String get settings_time2h => '२ तास';

  @override
  String get settings_sec2FA => 'दोन-घटक प्रमाणीकरण';

  @override
  String get settings_sec2FADesc => 'लॉगिनसाठी ओटीपी आवश्यक आहे';

  @override
  String get settings_secBiometric => 'बायोमेट्रिक प्रमाणीकरण';

  @override
  String get settings_secBiometricDesc => 'फिंगरप्रिंट/फेस आयडी वापरा';

  @override
  String get settings_dataTitle => 'डेटा आणि बॅकअप';

  @override
  String get settings_dataAutoBackup => 'ऑटो बॅकअप';

  @override
  String get settings_dataAutoBackupDesc =>
      'क्लाउडवर स्वयंचलितपणे डेटाचा बॅकअप घ्या';

  @override
  String get settings_dataBackupFreq => 'बॅकअप वारंवारता';

  @override
  String get settings_freqHourly => 'ताशी';

  @override
  String get settings_freqDaily => 'दररोज';

  @override
  String get settings_freqWeekly => 'साप्ताहिक';

  @override
  String get settings_freqMonthly => 'मासिक';

  @override
  String get settings_dataRetention => 'डेटा धारणा (दिवस)';

  @override
  String get settings_dataExportFormat => 'डीफॉल्ट निर्यात स्वरूप';

  @override
  String get settings_formatExcel => 'एक्सेल (.xlsx)';

  @override
  String get settings_formatCsv => 'सीएसव्ही';

  @override
  String get settings_formatPdf => 'पीडीएफ';

  @override
  String get settings_formatJson => 'जेएसओएन';

  @override
  String get settings_dataSyncing => 'क्लाउडसह डेटा सिंक करत आहे...';

  @override
  String get settings_dataSyncBtn => 'क्लाउडसह सिंक करा';

  @override
  String get notification_title => 'अधिसूचना';

  @override
  String get notification_markAsRead => 'सर्व वाचलेले म्हणून चिन्हांकित करा';

  @override
  String get notification_markAsReadSuccess =>
      'सर्व अधिसूचना वाचल्या गेल्या आहेत';

  @override
  String get notification_noNotifications => 'अद्याप कोणतीही अधिसूचना नाही';

  @override
  String get notification_type_info => 'माहिती';

  @override
  String get notification_type_success => 'यश';

  @override
  String get notification_type_warning => 'चेतावणी';

  @override
  String get notification_type_event => 'कार्यक्रम';

  @override
  String get notification_ago_m => 'मि. पूर्वी';

  @override
  String get notification_ago_h => 'ता. पूर्वी';

  @override
  String get notification_ago_d => 'दि. पूर्वी';

  @override
  String get notification_item1Title => 'नवीन मतदार जोडला';

  @override
  String notification_item1Msg(String ward) {
    return 'प्रभाग $ward मध्ये नवीन मतदार नोंदवला गेला आहे.';
  }

  @override
  String get notification_item2Title => 'सर्वेक्षण पूर्ण झाले';

  @override
  String notification_item2Msg(String booth) {
    return 'बूथ $booth साठी बूथ-स्तरीय सर्वेक्षण आता पूर्ण झाले आहे.';
  }

  @override
  String get notification_item3Title => 'सिस्टम अपडेट';

  @override
  String notification_item3Msg(String version) {
    return 'अ‍ॅप्लिकेशन आवृत्ती $version आता डाउनलोडसाठी उपलब्ध आहे.';
  }

  @override
  String get notification_item4Title => 'बैठकीची आठवण';

  @override
  String notification_item4Msg(String time) {
    return 'उद्या $time वाजता पक्ष कार्यकर्त्यांची बैठक नियोजित आहे.';
  }

  @override
  String get notification_time10Am => 'सकाळी १०';

  @override
  String get about_companyName => 'कोडक्राफ्ट सोल्यूशन्स';

  @override
  String about_experienceBadge(String years) {
    return '$years+ वर्षांचा अनुभव';
  }

  @override
  String about_description(String years, String candidates) {
    return 'कोडक्राफ्ट सोल्यूशन्स येथे आम्ही आधुनिक व्यवसाय आणि संस्थांसाठी स्केलेबल वेब, मोबाइल, एआय आणि एंटरप्राइझ सॉफ्टवेअर विकसित करतो.\n\n$years+ वर्षांच्या अभियांत्रिकी अनुभवासह आमची ६-टप्प्यांची कार्यपद्धती Discover → Plan → Design → Develop → Deploy → Support अशी आहे.\n\nआमची मूल्ये: साधेपणा • गुणवत्ता • सहकार्य • जबाबदारी • प्रभाव';
  }

  @override
  String get about_softwareTitle => 'उत्पादने आणि सोल्यूशन्स';

  @override
  String get about_softwareIntro =>
      'कोडक्राफ्ट सोल्यूशन्स निवडणूक व्यवस्थापन, एआय आणि व्यवसाय कामकाजासाठी प्रगत डिजिटल उत्पादने तयार करते:';

  @override
  String get about_software1 =>
      'कृष्णनीती — राजकीय व्यवस्थापन प्लॅटफॉर्म (वेब / क्लाउड)';

  @override
  String get about_software2 =>
      'वोटर कनेक्ट प्रो — निवडणूक व्यवस्थापन अ‍ॅप (Android / iOS)';

  @override
  String get about_software3 =>
      'बिल्डव्हिजन AI — 3D / AR / VR बांधकाम तंत्रज्ञान';

  @override
  String get about_software4 =>
      'लेजरओएस (LedgerOS) — क्लाउड व्यवसाय आणि ERP प्रणाली';

  @override
  String get about_servicesTitle => 'आमच्या सेवा';

  @override
  String get about_servicesDesc =>
      'सॉफ्टवेअर अभियांत्रिकी, सिस्टीम आर्किटेक्चर आणि UI/UX डिझाइनपासून ते कस्टम वेब व मोबाइल अ‍ॅप्स, AI व ऑटोमेशन सोल्यूशन्स आणि २४/७ क्लाउड सपोर्टपर्यंत सर्व तांत्रिक सेवा एकाच छताखाली उपलब्ध आहेत.';

  @override
  String get about_contactUs => 'संपर्क';

  @override
  String get about_office => 'पुणे मुख्यालय';

  @override
  String get about_officeAddress =>
      'विनायक, फ्लॅट क्र. १/१३, तळमजला, प्रभात रोड लेन क्र. १०, संजीवन आयुर्वेद जवळ, डेक्कन, पुणे ४११००४, महाराष्ट्र';

  @override
  String about_copyright(String year) {
    return '© $year कोडक्राफ्ट सोल्यूशन्स. सर्व हक्क राखीव.';
  }

  @override
  String get query_userNotSynced =>
      'वापरकर्ता अद्याप डेटाबेसशी सिंक केलेला नाही.';

  @override
  String query_errorFetching(String error) {
    return 'प्रश्न आणताना त्रुटी: $error';
  }

  @override
  String get query_fillRequired => 'कृपया सर्व आवश्यक फील्ड भरा';

  @override
  String get query_submitSuccess => 'प्रश्न यशस्वीरित्या सबमिट झाला!';

  @override
  String query_errorSubmitting(String error) {
    return 'प्रश्न सबमिट करताना त्रुटी: $error';
  }

  @override
  String get query_submitTab => 'प्रश्न सबमिट करा';

  @override
  String get query_myQueriesTab => 'माझे प्रश्न';

  @override
  String get query_submitNewTitle => 'नवीन प्रश्न सबमिट करा';

  @override
  String get query_titleLabel => 'प्रश्नाचे शीर्षक';

  @override
  String get query_titleHint => 'तुमच्या प्रश्नासाठी संक्षिप्त शीर्षक';

  @override
  String get query_categoryLabel => 'श्रेणी';

  @override
  String get query_priorityLabel => 'प्राधान्य';

  @override
  String get query_descriptionLabel => 'सविस्तर वर्णन';

  @override
  String get query_descriptionHint =>
      'कृपया तुमच्या प्रश्नाचे सविस्तर वर्णन करा...';

  @override
  String get query_submitting => 'सबमिट करत आहे...';

  @override
  String get query_noQueriesFound => 'कोणतेही प्रश्न आढळले नाहीत';

  @override
  String get query_noQueriesDesc =>
      'तुम्ही अद्याप कोणताही प्रश्न सबमिट केलेला नाही.';

  @override
  String get query_submitFirst => 'पहिला प्रश्न सबमिट करा';

  @override
  String get query_noTitle => 'शीर्षक नाही';

  @override
  String get query_generalCategory => 'सामान्य';

  @override
  String get query_officialResponse => 'अधिकृत प्रतिसाद';

  @override
  String get query_catBug => 'त्रुटी';

  @override
  String get query_catFeature => 'वैशिष्ट्य';

  @override
  String get query_catEnhancement => 'सुधारणा';

  @override
  String get query_catSupport => 'मदत';

  @override
  String get query_prioLow => 'कमी';

  @override
  String get query_prioMedium => 'मध्यम';

  @override
  String get query_prioHigh => 'उच्च';

  @override
  String get query_prioCritical => 'गंभीर';

  @override
  String get query_statusUnderReview => 'पुनरावलोकनाधीन';

  @override
  String get query_statusInProgress => 'प्रगतीपथावर';

  @override
  String get query_statusCompleted => 'पूर्ण झाले';

  @override
  String get survey_submitSuccess => 'सर्वेक्षण यशस्वीरित्या सबमिट झाले!';

  @override
  String get survey_newBtn => 'नवीन';

  @override
  String get survey_tabNonVoter => 'मतदान न करणारे';

  @override
  String get survey_tabNameWise => 'नावानुसार';

  @override
  String get survey_tabSocietyWise => 'सोसायटीनुसार';

  @override
  String get survey_nameWiseTitle => 'नावानुसार सर्वेक्षण';

  @override
  String get survey_societyWiseTitle => 'सोसायटीनुसार सर्वेक्षण';

  @override
  String get survey_noSurveys => 'कोणतेही सर्वेक्षण उपलब्ध नाही';

  @override
  String get survey_noSurveysDesc =>
      'नवीन सर्वेक्षण तयार करण्यासाठी जोडा बटणावर क्लिक करा';

  @override
  String get survey_createBtn => 'सर्वेक्षण तयार करा';

  @override
  String get survey_recentActivity => 'अलीकडील सर्वेक्षण क्रियाकलाप';

  @override
  String get survey_comingSoonDesc => 'ही सुविधा लवकरच येत आहे.';

  @override
  String get survey_formTitle => 'गैर-मतदार सर्वेक्षण फॉर्म';

  @override
  String get survey_voterNameRequired => 'मतदाराचे नाव *';

  @override
  String get survey_mobileRequired => 'मोबाइल नंबर *';

  @override
  String get survey_addressRequired => 'पूर्ण पत्ता *';

  @override
  String get survey_politicalPreference => 'राजकीय पसंती';

  @override
  String get survey_likelyToVote => 'मतदानाची शक्यता';

  @override
  String get survey_issuesConcerns => 'मुख्य समस्या/तक्रारी';

  @override
  String get survey_suggestions => 'सूचना';

  @override
  String get survey_submitBtn => 'सर्वेक्षण सबमिट करा';

  @override
  String get survey_partyA => 'पक्ष अ';

  @override
  String get survey_partyB => 'पक्ष ब';

  @override
  String get survey_independent => 'अपक्ष';

  @override
  String get survey_undecided => 'अनिश्चित';

  @override
  String get survey_definitely => 'निश्चितच';

  @override
  String get survey_probably => 'बहुधा';

  @override
  String get survey_maybe => 'कदाचित';

  @override
  String get survey_unlikely => 'अशक्य';

  @override
  String get survey_mockName1 => 'राज कुमार शर्मा';

  @override
  String get survey_mockName2 => 'सुनीता देवी';

  @override
  String get survey_mockName3 => 'अमित वर्मा';

  @override
  String survey_hoursAgo(String count) {
    return '$count तासांपूर्वी';
  }

  @override
  String survey_dayAgo(String count) {
    return '$count दिवसापूर्वी';
  }

  @override
  String survey_daysAgo(String count) {
    return '$count दिवसांपूर्वी';
  }

  @override
  String get survey_completedVolunteer => 'स्वयंसेवकाद्वारे पूर्ण';

  @override
  String get survey_completedFieldWorker =>
      'क्षेत्रीय कार्यकर्त्याद्वारे पूर्ण';

  @override
  String get survey_statusPending => 'प्रलंबित';

  @override
  String get survey_genericFormTitle => 'सर्वेक्षण फॉर्म';

  @override
  String get scanner_imageSelected => 'प्रतिमा निवडली';

  @override
  String scanner_galleryNote(String path) {
    return 'निवडलेली प्रतिमा: $path\n\nटीप: गॅलरीसाठी ओसीआर/क्यूआर प्रतिमा प्रक्रिया अद्याप लागू केलेली नाही.';
  }

  @override
  String get scanner_scannedData => 'स्कॅन केलेला डेटा';

  @override
  String get scanner_scanAgain => 'पुन्हा स्कॅन करा';

  @override
  String get scanner_title => 'दस्तऐवज स्कॅनर';

  @override
  String get scanner_placeFrame => 'दस्तऐवज चौकटीच्या आत ठेवा';

  @override
  String get scanner_gallery => 'गॅलरी';

  @override
  String get scanner_flash => 'फ्लॅश';

  @override
  String map_selectedCoords(String lat, String lng) {
    return 'निवडलेले: $lat, $lng';
  }

  @override
  String get map_directions => 'दिशानिर्देश';

  @override
  String map_wardTitle(String ward) {
    return 'प्रभाग $ward नकाशा';
  }

  @override
  String get map_tapHint =>
      'निर्देशांक/ठिकाणाचा तपशील पाहण्यासाठी नकाशावर टॅप करा.';

  @override
  String get map_traceTools => 'ट्रेस साधने';

  @override
  String get map_startTracing => 'मॅन्युअल ट्रेसिंग सुरू करा';

  @override
  String map_pointsPrompt(String count) {
    return 'बिंदू जोडण्यासाठी नकाशावर क्लिक करा.\nबिंदू: $count';
  }

  @override
  String get map_stopTracing => 'ट्रेसिंग थांबवा';

  @override
  String get map_undo => 'पूर्ववत करा';

  @override
  String get map_clear => 'साफ करा';

  @override
  String group_errorLoadingVoters(String error) {
    return 'मतदार लोड करताना त्रुटी: $error';
  }

  @override
  String get group_allAcNumbers => 'सर्व मतदारसंघ क्रमांक';

  @override
  String group_acNumber(String ac) {
    return 'मतदारसंघ क्र. $ac';
  }

  @override
  String group_totalCategories(String count) {
    return 'एकूण श्रेण्या: $count';
  }

  @override
  String group_rpcError(String error) {
    return 'त्रुटी: $error\nसुपरबेसमध्ये आरपीसी अस्तित्वात असल्याची खात्री करा.';
  }

  @override
  String get group_searchAddress => 'पत्ता शोधा...';

  @override
  String get group_searchBooth => 'बूथ शोधा...';

  @override
  String get group_searchCaste => 'जात शोधा...';

  @override
  String get group_searchEducation => 'शिक्षण शोधा...';

  @override
  String get group_searchHouseNumber => 'घर क्रमांक शोधा...';

  @override
  String get group_searchLastName => 'आडनाव शोधा...';

  @override
  String get group_searchNagar => 'नगर शोधा...';

  @override
  String get group_searchProfession => 'व्यवसाय शोधा...';

  @override
  String get group_searchSociety => 'सोसायटी शोधा...';

  @override
  String get duplicate_noFound => 'कोणतेही डुप्लिकेट मतदार आढळले नाहीत';

  @override
  String duplicate_relation(String relation) {
    return 'नाते: $relation';
  }

  @override
  String duplicate_serialPart(String serial, String partNo) {
    return 'अनुक्रमांक: $serial | भाग: $partNo';
  }

  @override
  String get special_removedSuccess => 'यशस्वीरित्या काढले';

  @override
  String special_errorRemoving(String error) {
    return 'काढताना त्रुटी: $error';
  }

  @override
  String get special_noFound => 'कोणतेही विशेष मतदार आढळले नाहीत';

  @override
  String get special_voted => 'मतदान झाले';

  @override
  String get special_pending => 'प्रलंबित';

  @override
  String get special_removeTooltip => 'विशेष स्थिती काढा';

  @override
  String special_serial(String serial) {
    return 'अनुक्रमांक: $serial';
  }

  @override
  String special_part(String partNo) {
    return 'भाग: $partNo';
  }

  @override
  String special_age(String age) {
    return 'वय: $age';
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
  String get about_brandShort => 'कोडक्राफ्ट सोल्यूशन्स';

  @override
  String get about_overview => 'संक्षिप्त माहिती';

  @override
  String about_phoneCopied(String phone) {
    return '$phone कॉपी केले';
  }

  @override
  String dashboard_bannerFallback(String number) {
    return 'बॅनर $number';
  }

  @override
  String get dashboard_liveBadge => 'लाइव्ह';

  @override
  String dashboard_logoutConfirm(String appName) {
    return 'तुम्हाला नक्की $appName मधून लॉग आउट करायचे आहे का?';
  }

  @override
  String dashboard_modulesCount(String count) {
    return '$count विभाग';
  }

  @override
  String get duplicate_allUnique =>
      'सक्रिय यादीतील सर्व मतदार नोंदी अद्वितीय आहेत.';

  @override
  String duplicate_clustersIdentified(String count) {
    return '$count संभाव्य दुबार गट आढळले';
  }

  @override
  String duplicate_entriesCount(String count) {
    return '$count नोंदी';
  }

  @override
  String get duplicate_scanning => 'मतदार यादी तपासली जात आहे...';

  @override
  String get duplicate_unableToFetch => 'दुबार यादी मिळवण्यात अडचण आली';

  @override
  String get familyMemberSlip_subtitle =>
      'कुटुंबानुसार डिजिटल मतदान स्लिप शेअर करा';

  @override
  String get familyMemberSlip_emptyTitle => 'कोणतेही कुटुंब उपलब्ध नाही';

  @override
  String get familyMemberSlip_emptySubtitle =>
      'यादीमध्ये कोणतेही कुटुंब गट उपलब्ध नाहीत.';

  @override
  String get familySlip_subtitle => 'व्हॉट्सॲपद्वारे थेट कुटुंब स्लिप पाठवा';

  @override
  String get familySlip_emptyTitle => 'कोणतेही कुटुंब सापडले नाही';

  @override
  String get familySlip_emptySubtitle =>
      'या यादीमध्ये कोणताही कुटुंब गट आढळला नाही.';

  @override
  String get familyVoting_subtitle => 'गटानुसार कुटुंब मतदान याद्या';

  @override
  String get familyVoting_emptySubtitle =>
      'या यादीमध्ये कोणतेही कुटुंब मतदान गट आढळले नाहीत.';

  @override
  String get familyWise_subtitle => 'आडनावानुसार गट केलेली कुटुंबे पहा';

  @override
  String get familyWise_emptyTitle => 'कोणतेही कुटुंब गट सापडले नाहीत';

  @override
  String get familyWise_emptySubtitle =>
      'सध्याच्या फिल्टरशी कोणताही कुटुंब गट जुळत नाही.';

  @override
  String group_allBoothNumbers(String count) {
    return 'सर्व मतदान केंद्र क्रमांक ($count)';
  }

  @override
  String group_partBoothNumber(String ac) {
    return 'भाग / बूथ क्र. $ac';
  }

  @override
  String group_categoriesCount(String count) {
    return '$count गट';
  }

  @override
  String get group_loadingCategories => 'मतदार गट लोड होत आहेत...';

  @override
  String get group_noMatchingCategories => 'जुळणारा गट सापडला नाही';

  @override
  String get group_noMatchingSubtitle =>
      'तुमच्या सध्याच्या शोध किंवा बूथ फिल्टरशी कोणताही गट जुळत नाही.';

  @override
  String get group_tapCategoryHint =>
      'फिल्टर केलेले मतदार पाहण्यासाठी कोणत्याही गटावर टॅप करा';

  @override
  String get group_unableToLoadCategories => 'गट लोड करता आले नाहीत';

  @override
  String group_votersCount(String count) {
    return '$count मतदार';
  }

  @override
  String get language_englishShort => 'इं';

  @override
  String login_encryptedSession(String appName, String version) {
    return '$appName आवृत्ती $version • सुरक्षित सत्र';
  }

  @override
  String get map_boundaryTools => 'प्रभाग सीमा साधने';

  @override
  String map_centerTooltip(String ward) {
    return 'प्रभाग $ward वर केंद्रित करा';
  }

  @override
  String map_customCount(String count) {
    return 'सानुकूल ($count)';
  }

  @override
  String map_subtitle(String ward) {
    return 'प्रभाग $ward सीमा व स्थान ट्रेसिंग';
  }

  @override
  String get map_tapInspectOrTrace =>
      'निर्देशांक पाहण्यासाठी किंवा क्षेत्र रेखाटण्यासाठी नकाशावर टॅप करा';

  @override
  String map_tapToPlace(String count) {
    return 'बिंदू जोडण्यासाठी नकाशावर कोठेही टॅप करा ($count जोडले)';
  }

  @override
  String get map_tracingActive => 'मॅन्युअल ट्रेसिंग सुरू';

  @override
  String map_wardLabel(String ward) {
    return 'प्रभाग $ward';
  }

  @override
  String get notification_allCaughtUp =>
      'सर्व वाचले आहे — कोणतीही प्रलंबित सूचना नाही';

  @override
  String notification_unreadAlerts(String count) {
    return '$count न वाचलेल्या सूचना';
  }

  @override
  String get query_headerSubtitle =>
      'अभिप्राय नोंदवा किंवा अधिकृत प्रतिसाद पहा';

  @override
  String get query_headerTitle => 'मदत व शंका';

  @override
  String get reports_catAll => 'सर्व';

  @override
  String get reports_catDemographics => 'लोकसंख्याशास्त्र';

  @override
  String get reports_catFamily => 'कुटुंब';

  @override
  String get reports_catLocation => 'स्थान';

  @override
  String get reports_catVoterLists => 'मतदार याद्या';

  @override
  String get reports_emptySubtitle =>
      'तुमच्या निवडलेल्या फिल्टर किंवा शोधाशी कोणताही अहवाल जुळत नाही.';

  @override
  String get reports_resetFilters => 'फिल्टर रीसेट करा';

  @override
  String get scanner_alignFrame => 'फ्रेममध्ये मतदार ओळखपत्र / क्यूआर कोड ठेवा';

  @override
  String get scanner_qrTitle => 'क्यूआर व ओळखपत्र स्कॅनर';

  @override
  String get search_emptySubtitle =>
      'कृपया तुमचा शोध किंवा बूथ फिल्टर बदलून पहा.';

  @override
  String get search_subtitle => '१५+ मतदार घटकांवर त्वरित शोध';

  @override
  String search_unableToLoad(String error) {
    return 'शोध यादी लोड करता आली नाही: $error';
  }

  @override
  String get settings_subtitle => 'खाते, प्रदर्शन व ॲप प्राधान्ये';

  @override
  String get special_emptySubtitle =>
      'या बूथमध्ये कोणताही मतदार प्राधान्य म्हणून नोंदवलेला नाही.';

  @override
  String get special_loadingPriority => 'प्राधान्य मतदार लोड होत आहेत...';

  @override
  String special_priorityCount(String count) {
    return '$count प्राधान्य मतदार';
  }

  @override
  String get special_unableToLoad => 'प्राधान्य यादी लोड करता आली नाही';

  @override
  String get splash_officialPortal => 'अधिकृत निवडणूक व्यवस्थापन पोर्टल';

  @override
  String splash_version(String version) {
    return 'आवृत्ती $version';
  }

  @override
  String get stats_ageSubtitle => 'वयोगटानुसार मतदारांची संख्या';

  @override
  String get stats_genderSubtitle => 'पुरुष व महिला मतदारांची टक्केवारी';

  @override
  String get stats_subtitle => 'मतदारांची सद्यस्थितीतील लोकसंख्या आकडेवारी';

  @override
  String get surveyForm_comingSoon =>
      'लक्ष्यित मतदार सर्वेक्षण फॉर्म पुढील अपडेटमध्ये उपलब्ध होईल.';

  @override
  String get surveyForm_subtitle => 'लक्ष्यित मतदार सर्वेक्षण प्रक्रिया';

  @override
  String get survey_dashboardSubtitle =>
      'क्षेत्रीय सर्वेक्षण मागोवा व संपर्क नोंदी';

  @override
  String get survey_formSubtitle => 'मतदार संपर्क व अभिप्राय नोंदवा';

  @override
  String get survey_latestSubmissions => 'अलीकडील क्षेत्रीय नोंदी';

  @override
  String get survey_nameWiseSubtitle =>
      'नावावर आधारित क्षेत्रीय सर्वेक्षण लवकरच उपलब्ध होईल.';

  @override
  String get survey_newVoterSurvey => 'नवीन मतदार सर्वेक्षण';

  @override
  String get survey_pendingReview => 'पुनरावलोकन प्रलंबित';

  @override
  String get survey_societyWiseSubtitle =>
      'सोसायटी स्तरावरील सर्वेक्षण लवकरच उपलब्ध होईल.';

  @override
  String get survey_startDesc =>
      'थेट क्षेत्रातून मतदारांचे प्राधान्य, समस्या आणि सूचना नोंदवा.';

  @override
  String get survey_startTitle => 'क्षेत्रीय सर्वेक्षण सुरू करा';

  @override
  String users_authorizedCount(String count) {
    return '$count अधिकृत';
  }

  @override
  String users_lastActiveOn(String date) {
    return 'अंतिम सक्रिय: $date';
  }

  @override
  String get users_noMatchSubtitle =>
      'तुमच्या शोधाशी कोणताही वापरकर्ता जुळत नाही.';

  @override
  String get users_subtitle => 'अधिकृत क्षेत्रीय पथक व सर्वेक्षण नोंदी';

  @override
  String users_surveyLogsFor(String name) {
    return 'सर्वेक्षण नोंदी • $name';
  }

  @override
  String get voter_profileHeader => 'मतदार प्रोफाइल';

  @override
  String get voter_residentialAddress => 'निवासी पत्ता';

  @override
  String get voter_serialNo => 'अनुक्रमांक';

  @override
  String voter_valueCopied(String label, String value) {
    return '$label कॉपी केले: $value';
  }

  @override
  String get common_refresh => 'रिफ्रेश';

  @override
  String get desktop_portal => 'डेस्कटॉप पोर्टल';

  @override
  String get desktop_fieldFamily => 'क्षेत्र व कुटुंब';

  @override
  String get desktop_collapseSidebar => 'साइडबार लहान करा';

  @override
  String get desktop_expandSidebar => 'साइडबार मोठा करा';

  @override
  String get desktop_administrator => 'प्रशासक';

  @override
  String desktop_portalSubtitle(String appName, String date) {
    return '$appName पोर्टल • $date';
  }

  @override
  String get desktop_quickJumpShort => 'त्वरित शोध...';

  @override
  String get desktop_quickJumpFull => 'कोणत्याही अहवालावर किंवा विभागात जा...';

  @override
  String get desktop_paletteHint => 'विभाग, अहवाल किंवा कृती टाइप करा...';

  @override
  String get desktop_noMatchingModules => 'जुळणारे विभाग सापडले नाहीत';

  @override
  String get desktop_catCore => 'मुख्य';

  @override
  String get desktop_catReports => 'अहवाल';

  @override
  String get desktop_catFilter => 'फिल्टर';

  @override
  String get desktop_catTools => 'साधने';

  @override
  String get desktop_catSystem => 'प्रणाली';

  @override
  String get desktop_refreshStats => 'आकडेवारी रिफ्रेश करा';

  @override
  String get desktop_boothAnalytics => 'बूथ विश्लेषण';

  @override
  String get desktop_viewBadge => 'पहा';

  @override
  String get desktop_demographics => 'लोकसंख्याशास्त्र';

  @override
  String get desktop_chartsBadge => 'तक्ते';

  @override
  String desktop_reportsCount(String count) {
    return '$count अहवाल';
  }

  @override
  String get desktop_selectVoterTitle => 'मतदार निवडा';

  @override
  String get desktop_selectVoterSubtitle =>
      'संपूर्ण माहिती पाहण्यासाठी डावीकडील यादीतून कोणत्याही मतदारावर क्लिक करा.';

  @override
  String get desktop_electoralDetails => 'निवडणूक तपशील';

  @override
  String get desktop_loginTagline =>
      'अधिकृत निवडणूक व बूथ व्यवस्थापन डेस्कटॉप पोर्टल';

  @override
  String get desktop_featLookupTitle => 'त्वरित मतदार शोध';

  @override
  String get desktop_featLookupDesc =>
      'मतदार याद्या, भाग क्रमांक आणि बूथमध्ये त्वरित शोधा.';

  @override
  String get desktop_featAnalyticsTitle => 'लोकसंख्या व बूथ विश्लेषण';

  @override
  String get desktop_featAnalyticsDesc =>
      'वय, लिंग, जात आणि पत्त्याचे सविस्तर विश्लेषण.';

  @override
  String get desktop_featSyncTitle => 'एकत्रित मोबाईल व डेस्कटॉप सिंक';

  @override
  String get desktop_featSyncDesc =>
      'सुपबेससह अखंडपणे सिंक केलेली एकच प्रणाली.';

  @override
  String desktop_loginFooter(String version) {
    return 'आवृत्ती $version • कृष्णा कन्सल्टंट, पुणे';
  }

  @override
  String get settings_toolsTitle => 'मदत, सूचना व साधने';

  @override
  String get settings_notificationsDesc =>
      'अलीकडील मतदार व सर्वेक्षण सूचना पहा';

  @override
  String get settings_scannerDesc => 'मतदार ओळखपत्र किंवा क्यूआर कोड स्कॅन करा';

  @override
  String get scanner_desktopNote =>
      'थेट कॅमेरा बारकोड स्कॅनिंग मोबाईल डिव्हाइसवर उपलब्ध आहे. डेस्कटॉपवर तुम्ही इमेज फाइल निवडू शकता किंवा ओळखपत्राद्वारे थेट मतदार शोधू शकता.';

  @override
  String get scanner_selectImage => 'इमेज निवडा';

  @override
  String get scanner_searchById => 'आयडीने शोधा';

  @override
  String group_allPartBooths(String count) {
    return 'सर्व भाग / बूथ क्रमांक ($count)';
  }

  @override
  String group_partBoothItem(String ac) {
    return 'भाग / बूथ $ac';
  }

  @override
  String duplicate_clustersTitle(String count) {
    return '$count संभाव्य दुबार गट';
  }

  @override
  String special_votersTitle(String count) {
    return '$count विशेष मतदार';
  }

  @override
  String get survey_backToSurveys => 'सर्वेक्षणांकडे परत जा';

  @override
  String get survey_createFormTitle => 'नवीन गैर-मतदार सर्वेक्षण फॉर्म';

  @override
  String get survey_newSurveyBtn => 'नवीन सर्वेक्षण';

  @override
  String get survey_profession => 'व्यवसाय';

  @override
  String get familyWise_moduleTitle => 'कुटुंबवार विभाग';

  @override
  String get familyWise_comingSoon =>
      'कुटुंब गटवारी आणि विश्लेषण पुढील अपडेटमध्ये उपलब्ध होईल.';

  @override
  String get familySlip_generatorTitle => 'कुटुंब स्लिप जनरेटर';

  @override
  String get familySlip_comingSoon =>
      'प्रिंट करण्यायोग्य कुटुंब मतदान स्लिप पुढील अपडेटमध्ये उपलब्ध होतील.';

  @override
  String get familySlip_subtitleShort =>
      'प्रिंट करण्यायोग्य कुटुंब मतदान स्लिप';

  @override
  String get familyVoting_comingSoon =>
      'कुटुंब मतदान स्थिती मागोवा पुढील अपडेटमध्ये उपलब्ध होईल.';

  @override
  String get familyVoting_subtitleShort =>
      'कुटुंब मतदान स्थिती व संपर्क मागोवा';

  @override
  String get familyMemberSlip_comingSoon =>
      'सदस्य-निहाय मतदान स्लिप पुढील अपडेटमध्ये उपलब्ध होईल.';

  @override
  String get familyMemberSlip_subtitleShort =>
      'कुटुंबानुसार वैयक्तिक मतदान स्लिप';

  @override
  String get search_ageFrom => 'वय (पासून)';

  @override
  String get search_ageTo => 'वय (पर्यंत)';

  @override
  String get search_allGenders => 'सर्व लिंग';

  @override
  String get common_apply => 'लागू करा';

  @override
  String get voter_relation => 'नातेसंबंध';

  @override
  String get voter_relationType => 'नात्याचा प्रकार';

  @override
  String get voter_relFather => 'वडील';

  @override
  String get voter_relHusband => 'पती';

  @override
  String get voter_relMother => 'आई';

  @override
  String get voter_relWife => 'पत्नी';

  @override
  String get voter_relOther => 'इतर';

  @override
  String get voter_relGuardian => 'पालक';

  @override
  String get voter_familyMembers => 'कुटुंबातील सदस्य';

  @override
  String get voter_noFamilyMembers =>
      'या बुथ/घरामध्ये इतर कुटुंबातील सदस्य आढळले नाहीत.';

  @override
  String get voter_relSon => 'मुलगा';

  @override
  String get voter_relDaughter => 'मुलगी';

  @override
  String get voter_relBrother => 'भाऊ';

  @override
  String get voter_relSister => 'बहीण';

  @override
  String get voter_relHead => 'कुटुंबप्रमुख';

  @override
  String get voter_relDaughterInLaw => 'सून';

  @override
  String get voter_relGrandson => 'नातू';

  @override
  String get voter_relGranddaughter => 'नात';

  @override
  String get voter_relGranddaughterInLaw => 'नातसून';

  @override
  String get voter_relSisterInLaw => 'भावजय';

  @override
  String get voter_relNephew => 'पुतण्या';

  @override
  String get voter_relNiece => 'पुतणी';

  @override
  String get voter_relGreatGrandson => 'पणतू';

  @override
  String get voter_relGreatGranddaughter => 'पणती';

  @override
  String get voter_relRelative => 'कुटुंब';

  @override
  String get voter_acNo => 'विधानसभा क्र.';

  @override
  String get voter_birthday => 'वाढदिवस';

  @override
  String get voter_campaignSurveyTitle => 'सर्वेक्षण व मोहीम स्थिती';

  @override
  String get voter_votingStatus => 'मतदान स्थिती';

  @override
  String get voter_visitedBy => 'भेट देणारा / कार्यकर्ता';

  @override
  String get voter_favourStatus => 'समर्थन स्थिती';

  @override
  String get voter_surveyStatus => 'सर्वेक्षण स्थिती';

  @override
  String get voter_roleTag => 'भूमिका / विभाग टॅग';

  @override
  String get voter_specialVoter => 'विशेष मतदार';

  @override
  String get voter_deceased => 'मयत';

  @override
  String get voter_yes => 'होय';

  @override
  String get voter_visited => 'भेट दिली';

  @override
  String get voter_notVisited => 'प्रलंबित';

  @override
  String get voter_editDetails => 'माहिती संपादित करा';

  @override
  String get voter_updateDetails => 'माहिती अद्ययावत करा';

  @override
  String get voter_editExistingTitle => 'उपलब्ध माहिती संपादित करा';

  @override
  String get voter_editExistingSubtitle =>
      'या मतदार प्रोफाइलवर सध्या उपलब्ध असलेली माहिती बदला.';

  @override
  String get voter_updateMissingTitle => 'उर्वरित माहिती भरा';

  @override
  String get voter_updateMissingSubtitle =>
      'या मतदार प्रोफाइलवर उपलब्ध नसलेली माहिती येथे भरा.';

  @override
  String get voter_noExistingEditable =>
      'संपादित करण्याजोगी सध्याची माहिती नाही. नवीन माहिती जोडण्यासाठी माहिती अद्ययावत करा वापरा.';

  @override
  String get voter_allFieldsFilled =>
      'सर्व माहिती आधीच भरलेली आहे. बदलासाठी माहिती संपादित करा वापरा.';

  @override
  String get voter_fullNameLocal => 'पूर्ण नाव (मराठी)';

  @override
  String get voter_fullNameEng => 'पूर्ण नाव (इंग्रजी)';

  @override
  String get voter_relationLocal => 'नातेवाईकाचे नाव (मराठी)';

  @override
  String get voter_relationEng => 'नातेवाईकाचे नाव (इंग्रजी)';

  @override
  String get voter_saveChanges => 'बदल जतन करा';

  @override
  String get voter_saving => 'जतन करत आहे...';

  @override
  String get voter_detailsUpdated => 'मतदाराची माहिती अद्ययावत झाली';

  @override
  String get team_title => 'माझी टीम';

  @override
  String get team_subtitle => 'आयडी व फीचर प्रवेश व्यवस्थापित करा';

  @override
  String get team_addMember => 'सदस्य जोडा';

  @override
  String get team_editMember => 'सदस्य संपादित करा';

  @override
  String get team_deleteMember => 'सदस्य काढा';

  @override
  String team_deleteConfirm(String name) {
    return '$name यांना काढायचे का?';
  }

  @override
  String get team_loginId => 'लॉगिन आयडी';

  @override
  String get team_loginIdHint => 'उदा. booth_01 किंवा ईमेल';

  @override
  String get team_password => 'पासवर्ड';

  @override
  String get team_newPasswordHint => 'सध्याचा ठेवण्यासाठी रिकामे सोडा';

  @override
  String get team_role => 'भूमिका';

  @override
  String get team_status => 'स्थिती';

  @override
  String get team_active => 'सक्रिय';

  @override
  String get team_suspended => 'निलंबित';

  @override
  String get team_fullAccess => 'संपूर्ण प्रवेश';

  @override
  String team_selectedFeatures(String count) {
    return '$count वैशिष्ट्ये';
  }

  @override
  String get team_selectAll => 'सर्व';

  @override
  String get team_clearAll => 'काहीही नाही';

  @override
  String get team_noMembers => 'टीम सदस्य नाहीत';

  @override
  String get team_noMembersSubtitle => 'सदस्य आयडी जोडा व वैशिष्ट्ये निवडा.';

  @override
  String get team_credentialsReady => 'खाते तयार झाले';

  @override
  String get team_featurePermissions => 'वैशिष्ट्य प्रवेश';

  @override
  String get special_listTitle => 'विशेष मतदार यादी';

  @override
  String get special_addVoter => 'मतदार जोडा';

  @override
  String get special_selectVoterTitle => 'विशेष मतदार जोडा';

  @override
  String get special_addBtn => 'जोडा';

  @override
  String get special_addedSuccess => 'मतदार विशेष यादीत जोडला';

  @override
  String get special_completed => 'पूर्ण';

  @override
  String get special_allStatus => 'सर्व स्थिती';

  @override
  String get special_addToSpecial => 'विशेष मतदारांमध्ये जोडा';

  @override
  String get special_selectLoaded => 'सर्व निवडा';

  @override
  String special_addSelectedCount(String count) {
    return 'निवडलेले जोडा ($count)';
  }

  @override
  String special_addedMultipleSuccess(String count) {
    return '$count मतदार विशेष यादीत जोडले';
  }

  @override
  String get voter_addToSpecial => 'विशेष जोडा';

  @override
  String get voter_removeFromSpecial => 'विशेष मतदार';

  @override
  String get offline_title => 'ऑफलाइन लोकल डेटाबेस';

  @override
  String get offline_downloadDesc =>
      'शोध व याद्या मिलिसेकंदात लोकल चालवण्यासाठी एकदाच मतदार यादी डाउनलोड करा. फक्त बदल सर्व्हरवर सिंक होतात.';

  @override
  String get offline_downloadBtn => 'ऑफलाइन डेटा डाउनलोड करा';

  @override
  String get offline_redownloadBtn => 'संपूर्ण डेटा पुन्हा डाउनलोड करा';

  @override
  String offline_downloading(String done, String total) {
    return '$done / $total मतदार डाउनलोड होत आहेत...';
  }

  @override
  String offline_ready(String count) {
    return 'ऑफलाइन तयार ($count मतदार)';
  }

  @override
  String get offline_syncNow => 'बदल सिंक करा';

  @override
  String get offline_deleteBtn => 'ऑफलाइन डेटा हटवा';

  @override
  String offline_pendingEdits(String count) {
    return '$count सर्व्हर बदल प्रलंबित';
  }

  @override
  String offline_syncSuccess(String pushed, String pulled) {
    return 'सिंक पूर्ण: $pushed अपलोड, $pulled अपडेट';
  }

  @override
  String get offline_setupTitle => 'मतदारसंघ डेटा डाउनलोड करा';

  @override
  String get offline_setupSubtitle =>
      'अॅप सध्या 0-स्थितीत आहे. सर्व शोध, याद्या व अहवाल लोकल चालवण्यासाठी या मतदारसंघाचा डेटाबेस एकदाच डाउनलोड करा. फक्त बदल सर्व्हरवर सिंक होतील.';

  @override
  String get offline_zeroStateBadge => '0 मतदार लोड · डाउनलोड आवश्यक';

  @override
  String get offline_checkingLocal => 'लोकल डेटाबेस तपासत आहे...';
}
