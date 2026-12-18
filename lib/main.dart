import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';
import 'services/auth_service.dart';
import 'services/api_service.dart';
import 'services/notification_service.dart';
import 'services/locale_service.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/campaigns_screen.dart';
import 'screens/redeem_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/product_approval_screen.dart';
import 'screens/branches_screen.dart';
import 'screens/survey_screen.dart';
import 'screens/wheel_screen.dart';
import 'screens/shop_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/checkout_screen.dart';
import 'screens/shop_orders_screen.dart';
import 'services/cart_service.dart';
import 'utils/app_theme.dart';
import 'utils/app_constants.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  print('Background message received: ${message.messageId}');
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Firebase yalnızca Android/iOS'ta çalışır (web ve masaüstünde devre dışı)
  final firebaseSupported = !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  if (firebaseSupported) {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
      await NotificationService.initialize();
    } catch (e) {
      print('Firebase init failed: $e');
    }
  }

  runApp(const ReevPointsApp());
}

class ReevPointsApp extends StatelessWidget {
  const ReevPointsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthService()),
        Provider(create: (_) => ApiService()),
        Provider(create: (_) => NotificationService()),
        ChangeNotifierProvider(create: (_) => LocaleService()),
        ChangeNotifierProvider(create: (_) => CartService()),
      ],
      child: const _AppShell(),
    );
  }
}

/// Uygulama açılışında oturum durumunun yüklenmesini bekleyip
/// splash ekranı göstermeden doğrudan ilgili sayfaya yönlendirir.
class StartupGate extends StatelessWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();

    if (!authService.isReady) {
      return Scaffold(
        body: Container(
          decoration: AppTheme.backgroundDecoration,
          child: const Center(
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          ),
        ),
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      Navigator.of(context).pushReplacementNamed(
        authService.isAuthenticated && authService.user != null
            ? '/dashboard'
            : '/login',
      );
    });

    return const Scaffold(body: SizedBox.shrink());
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell();

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleService>().locale;
    return MaterialApp(
        title: 'REEV POINTS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: '/startup',
        routes: {
          '/startup': (context) => const StartupGate(),
          '/splash': (context) => const SplashScreen(),
          '/login': (context) => const LoginScreen(),
          '/register': (context) => const RegisterScreen(),
          '/forgot-password': (context) => const ForgotPasswordScreen(),
          '/dashboard': (context) => const DashboardScreen(),
          '/campaigns': (context) => const CampaignsScreen(),
          '/redeem': (context) => const RedeemScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/product-approval': (context) => const ProductApprovalScreen(),
          '/branches': (context) => const BranchesScreen(),
          '/wheel': (context) => const WheelScreen(),
          '/shop': (context) => const ShopScreen(),
          '/cart': (context) => const CartScreen(),
          '/checkout': (context) => const CheckoutScreen(),
          '/shop-orders': (context) => const ShopOrdersScreen(),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/reset-password') {
            final email = settings.arguments as String;
            return MaterialPageRoute(
              builder: (context) => ResetPasswordScreen(email: email),
            );
          } else if (settings.name == '/survey') {
            final survey = settings.arguments as Map<String, dynamic>;
            return MaterialPageRoute(
              builder: (context) => SurveyScreen(survey: survey),
            );
          }
          return null;
        },
        locale: locale,
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('tr', 'TR'),
          Locale('en', 'US'),
        ],
    );
  }
}

