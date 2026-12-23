import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SupportedLanguageOption {
  final Locale locale;
  final String nativeName;
  final String englishName;

  const SupportedLanguageOption({
    required this.locale,
    required this.nativeName,
    required this.englishName,
  });
}

/// Manages persisted app locale across English (`en`), Hindi (`hi`),
/// and Marathi (`mr`), structured cleanly so Tamil (`ta`) / Telugu (`te`)
/// can be added simply by dropping `.arb` files and adding entries here.
class LocaleService extends ChangeNotifier {
  LocaleService._();

  static final LocaleService instance = LocaleService._();
  static const String _prefKey = 'mymoney_app_locale_code_v1';

  static const List<SupportedLanguageOption> supportedOptions = [
    SupportedLanguageOption(
      locale: Locale('en'),
      nativeName: 'English',
      englishName: 'English',
    ),
    SupportedLanguageOption(
      locale: Locale('hi'),
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
    ),
    SupportedLanguageOption(
      locale: Locale('mr'),
      nativeName: 'मराठी',
      englishName: 'Marathi',
    ),
  ];

  Locale _locale = const Locale('en');
  Locale get locale => _locale;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_prefKey) ?? 'en';
    _locale = Locale(code);
    notifyListeners();
  }

  Future<void> setLocale(Locale newLocale) async {
    if (_locale.languageCode == newLocale.languageCode) return;
    _locale = Locale(newLocale.languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, newLocale.languageCode);
    notifyListeners();
  }

  /// Suggests a default language/currency from an optional country/state code.
  static ({Locale locale, String currency}) suggestFromRegion(String? region) {
    final r = (region ?? '').trim().toUpperCase();
    return switch (r) {
      'MH' || 'MAHARASHTRA' => (locale: const Locale('mr'), currency: 'INR'),
      'DL' || 'UP' || 'MP' || 'RJ' || 'BR' || 'HR' => (
        locale: const Locale('hi'),
        currency: 'INR',
      ),
      'US' => (locale: const Locale('en'), currency: 'USD'),
      'GB' || 'UK' => (locale: const Locale('en'), currency: 'GBP'),
      'AE' => (locale: const Locale('en'), currency: 'AED'),
      'EU' || 'DE' || 'FR' => (locale: const Locale('en'), currency: 'EUR'),
      _ => (locale: const Locale('en'), currency: 'INR'),
    };
  }
}
