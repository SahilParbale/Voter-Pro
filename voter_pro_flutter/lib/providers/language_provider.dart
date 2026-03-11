import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:voter_pro_flutter/core/constants.dart';

// ───────────────────────────────────────────────
// Language notifier (replaces LanguageContext.tsx)
// ───────────────────────────────────────────────
class LanguageNotifier extends StateNotifier<Locale> {
  LanguageNotifier() : super(const Locale('en')) {
    _restoreLanguage();
  }

  static const _storageKey = 'app_language';

  Future<void> _restoreLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_storageKey) ?? kLangEn;
    state = Locale(lang);
  }

  Future<void> setLanguage(String langCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, langCode);
    state = Locale(langCode);
  }
}

final languageProvider = StateNotifierProvider<LanguageNotifier, Locale>(
  (_) => LanguageNotifier(),
);
