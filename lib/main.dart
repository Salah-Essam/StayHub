import 'package:flutter/material.dart';
import 'package:stayhub/core/localization/app_locale.dart';
import 'package:stayhub/core/theme/app_colors.dart';
import 'package:stayhub/core/theme/app_theme.dart';
import 'package:stayhub/features/Home/presentation/home_screen.dart';
import 'package:stayhub/features/auth/data/auth_storage.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
          title: 'StayHub',
          debugShowCheckedModeBanner: false,
          locale: locale,
          theme: AppTheme.buildTheme(isAr: isArabic),
          builder: (context, child) {
            return Directionality(
              textDirection: isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child!,
            );
          },
          home: const AppBootstrap(),
        );
      },
    );
  }
}

/// يقرأ الجلسة المحفوظة عند بدء التطبيق ويوجّه المستخدم:
/// - لو فيه توكن محفوظ + "تذكرني" مفعّل → HomeScreen بالجلسة المحفوظة.
/// - غير كده → HomeScreen كزائر مع إمكانية تسجيل الدخول في أي وقت.
class AppBootstrap extends StatefulWidget {
  const AppBootstrap({super.key});

  @override
  State<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends State<AppBootstrap> {
  late final Future<_BootstrapResult> _future;

  @override
  void initState() {
    super.initState();
    _future = _loadSession();
  }

  Future<_BootstrapResult> _loadSession() async {
    final storage = AuthStorage.instance;
    final remember = await storage.isRememberMeEnabled();
    if (!remember) return const _BootstrapResult.loggedOut();

    final token = await storage.readAccessToken();
    if (token == null || token.trim().isEmpty) {
      return const _BootstrapResult.loggedOut();
    }
    final user = await storage.readUser();
    return _BootstrapResult.loggedIn(accessToken: token, user: user);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_BootstrapResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Scaffold(
            backgroundColor: AppColors.creamBg,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.terracotta),
            ),
          );
        }

        final result = snapshot.data;
        if (result != null && result.isLoggedIn) {
          return HomeScreen(
            accessToken: result.accessToken,
            currentUser: result.user,
          );
        }
        return const HomeScreen();
      },
    );
  }
}

class _BootstrapResult {
  final bool isLoggedIn;
  final String? accessToken;
  final Map<String, dynamic>? user;

  const _BootstrapResult._({
    required this.isLoggedIn,
    this.accessToken,
    this.user,
  });

  const _BootstrapResult.loggedOut() : this._(isLoggedIn: false);

  const _BootstrapResult.loggedIn({
    required String accessToken,
    Map<String, dynamic>? user,
  }) : this._(isLoggedIn: true, accessToken: accessToken, user: user);
}
