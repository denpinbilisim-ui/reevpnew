import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../l10n/app_strings.dart';
import '../utils/app_constants.dart';

class LocaleService extends ChangeNotifier {
  static String _localeCode = 'tr';

  String get localeCode => _localeCode;
  Locale get locale => Locale(_localeCode);

  LocaleService() {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(AppConstants.languageKey);
      if (saved != null &&
          AppConstants.supportedLanguages.any((l) => l['code'] == saved)) {
        _localeCode = saved;
        notifyListeners();
      }
    } catch (e) {
      print('Error loading locale: $e');
    }
  }

  Future<void> setLocale(String code) async {
    if (_localeCode == code) return;
    _localeCode = code;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(AppConstants.languageKey, code);
    } catch (e) {
      print('Error saving locale: $e');
    }
  }

  /// Türkçe anahtarı mevcut dile çevirir. {arg} placeholder'larını args ile doldurur.
  /// tr dilinde veya çeviri yoksa anahtarın kendisi döner.
  static String translate(String key, [Map<String, String>? args]) {
    String result = key;
    if (_localeCode != 'tr') {
      result = AppStrings.en[key] ?? key;
    }
    if (args != null) {
      args.forEach((k, v) {
        result = result.replaceAll('{$k}', v);
      });
    }
    return result;
  }
}

extension LocaleContext on BuildContext {
  /// Build içinde kullanılır — dil değişince widget'ı yeniden çizer.
  String t(String key, [Map<String, String>? args]) {
    watch<LocaleService>();
    return LocaleService.translate(key, args);
  }
}
