import 'package:flutter/material.dart';

class AppLocaleController {
  static final ValueNotifier<Locale> localeNotifier =
      ValueNotifier<Locale>(const Locale('en'));

  static bool get isArabic => localeNotifier.value.languageCode == 'ar';

  static void toggleLanguage() {
    localeNotifier.value =
        isArabic ? const Locale('en') : const Locale('ar');
  }

  static void setLocale(String languageCode) {
    localeNotifier.value = Locale(languageCode);
  }

  static String tr(String en, String ar) {
    return isArabic ? ar : en;
  }
}

class LanguageToggleButton extends StatelessWidget {
  const LanguageToggleButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocaleController.localeNotifier,
      builder: (context, locale, _) {
        final isAr = locale.languageCode == 'ar';
        return TextButton.icon(
          onPressed: AppLocaleController.toggleLanguage,
          icon: const Icon(Icons.language, size: 18),
          label: Text(
            isAr ? 'EN' : 'عربي',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
