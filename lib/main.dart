import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/features/Home/presentation/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLocaleController.localeNotifier,
      builder: (context, locale, _) {
        final isArabic = locale.languageCode == 'ar';
        return MaterialApp(
          title: 'StayHub Wireframes',
          debugShowCheckedModeBanner: false,
          locale: locale,
          theme: ThemeData(
            primarySwatch: Colors.teal,
            useMaterial3: true,
            scaffoldBackgroundColor: Colors.grey.shade50,
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child!,
            );
          },
          home: const HomeScreen(),
        );
      },
    );
  }
}
