import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _languageKey = 'selected_language';
  
  Locale _currentLocale = const Locale('en', 'US');
  
  Locale get currentLocale => _currentLocale;

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final languageCode = prefs.getString(_languageKey) ?? 'en';
    
    // Find the matching supported locale
    final matchingLocale = supportedLocales.firstWhere(
      (locale) => locale.languageCode == languageCode,
      orElse: () => const Locale('en', 'US'), // Default fallback
    );
    
    _currentLocale = matchingLocale;
    notifyListeners();
  }

  Future<void> setLanguage(Locale locale) async {
    _currentLocale = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, locale.languageCode);
    notifyListeners();
  }

  List<Locale> get supportedLocales => [
    const Locale('en', 'US'), // English
    const Locale('es', 'ES'), // Spanish
    const Locale('fr', 'FR'), // French
    const Locale('ar', 'SA'), // Arabic
  ];

  String getLanguageName(Locale locale) {
    switch (locale.languageCode) {
      case 'en':
        return 'English';
      case 'es':
        return 'Español';
      case 'fr':
        return 'Français';
      case 'ar':
        return 'العربية';
      default:
        return 'English';
    }
  }

  String getCurrentLanguageName() {
    return getLanguageName(_currentLocale);
  }

  // Helper method to ensure we always have a valid locale
  Locale getValidLocale() {
    // Check if current locale is in supported locales
    final isValid = supportedLocales.any(
      (locale) => locale.languageCode == _currentLocale.languageCode,
    );
    
    if (isValid) {
      return _currentLocale;
    } else {
      // Return default locale if current is not supported
      return const Locale('en', 'US');
    }
  }
}
