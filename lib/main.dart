import 'package:crud/theme.dart';
import 'package:crud/services/auth_service.dart';
import 'package:crud/views/auth_view.dart';
import 'package:crud/views/onboarding_view.dart';
import 'package:crud/views/expenses_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Inicializa los datos de formato de fecha en español.
  await initializeDateFormatting('es');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control de Gastos',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const AppEntry(),
    );
  }
}

class AppEntry extends StatelessWidget {
  const AppEntry({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<bool>>(
      future: Future.wait([
        AuthService.instance.isLoggedIn(),
        AuthService.instance.isOnboardingCompleted(),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.accent),
            ),
          );
        }

        final isLoggedIn = snapshot.data?[0] ?? false;
        final isOnboardingCompleted = snapshot.data?[1] ?? false;

        if (!isLoggedIn) {
          return const AuthView();
        } else if (!isOnboardingCompleted) {
          return const OnboardingView();
        } else {
          return const ExpensesView();
        }
      },
    );
  }
}
