import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'features/splash/splash_screen.dart';
import 'features/auth/login/login_screen.dart';
import 'features/admin/admin_home.dart';
import 'features/auth/register_admin/register_admin.dart';
import 'features/admin/employees/add_employee_screen.dart';
import 'features/admin/AdminProfilePage/adminprofilepage.dart';
import 'features/auth/resetpass/resetpasswordscreen.dart';
import 'features/employee/dashboard/employee_dashboard_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:attendix/features/language/app_language.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppText.loadLanguage();
  await Supabase.initialize(
    url: 'https://eppuystjwwtpnyhymcsz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImVwcHV5c3Rqd3d0cG55aHltY3N6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzYxODU2MTksImV4cCI6MjA5MTc2MTYxOX0.rKqP3wryGmwfpKPx0tthctLemrzU5Lh-ndP_oJbAnA4',
    authOptions: const FlutterAuthClientOptions(autoRefreshToken: true),
  );

  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();

    Supabase.instance.client.auth.onAuthStateChange.listen((data) {
      final event = data.event;

      if (event == AuthChangeEvent.passwordRecovery) {
        navigatorKey.currentState?.pushNamed('/reset-password');
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: AppText.langNotifier,
      builder: (context, value, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          navigatorKey: navigatorKey,

          locale: Locale(value),

          supportedLocales: const [Locale('en'), Locale('ar')],

          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          initialRoute: '/',

          routes: {
            '/': (context) => const SplashScreen(),
            '/login': (context) => const LoginScreen(),
            '/register-admin': (context) => const RegisterAdminScreen(),
            '/admin': (context) => const AdminHome(),
            '/employee': (context) => const EmployeeHomePage(),
            '/add-employee': (context) => const AddEmployeeScreen(),
            '/admin-profile': (context) => const AdminProfilePage(),
            '/reset-password': (_) => const ResetPasswordScreen(),
          },
        );
      },
    );
  }
}
