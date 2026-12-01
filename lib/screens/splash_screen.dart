import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;

  String? _splashImageUrl;
  String? _loginLogoUrl;
  bool _splashReady = false;
  bool _navigated = false;
  final ApiService _apiService = ApiService();
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;

  // Admin panelden gelen splash süresi (milisaniye)
  int _splashDurationMs = 2500;
  final DateTime _startTime = DateTime.now();
  DateTime? _imageReadyAt;
  int _navGen = 0;

  @override
  void initState() {
    super.initState();
    _loadLoginLogo();
    _loadSplashImage();

    _animationController = AnimationController(
      duration: AppConstants.longAnimation,
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _animationController.forward();

    // Varsayılan süre ile başla; API'den admin ayarı gelince güncellenir
    _scheduleNavigation();
  }

  // Splash'in ekranda kalma süresini planlar.
  // Admin süresi dolmadan navigasyon yapılmaz; görsel geç yüklenirse
  // görselin en az ~1.5 sn görünmesi için süre uzatılabilir.
  void _scheduleNavigation() {
    final gen = ++_navGen;
    DateTime deadline = _startTime.add(Duration(milliseconds: _splashDurationMs));

    if (_splashReady && _imageReadyAt != null) {
      final imageMs = _splashDurationMs < 1500 ? _splashDurationMs : 1500;
      final imageDeadline = _imageReadyAt!.add(Duration(milliseconds: imageMs));
      if (imageDeadline.isAfter(deadline)) {
        deadline = imageDeadline;
      }
    }

    var waitMs = deadline.difference(DateTime.now()).inMilliseconds;
    if (waitMs < 0) waitMs = 0;

    Future.delayed(Duration(milliseconds: waitMs), () {
      if (gen == _navGen) _goNext();
    });
  }

  void _goNext() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final authService = Provider.of<AuthService>(context, listen: false);
    if (authService.isAuthenticated && authService.user != null) {
      Navigator.of(context).pushReplacementNamed('/dashboard');
    } else {
      Navigator.of(context).pushReplacementNamed('/login');
    }
  }

  Future<void> _loadLoginLogo() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}/api/login-logo'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _loginLogoUrl = data['login_logo_url'];
          });
        }
      }
    } catch (e) {
      print('Login logo yüklenirken hata: $e');
    }
  }

  Future<void> _loadSplashImage() async {
    try {
      final response = await _apiService.getSplashImage();
      if (response['success'] == true && mounted) {
        // Admin panelden gelen splash süresini uygula
        final durationMs = response['duration_ms'];
        if (durationMs is num) {
          _splashDurationMs = durationMs.toInt().clamp(500, 60000);
          _scheduleNavigation();
        }

        if (response['has_splash'] == true &&
            response['splash_url'] != null) {
          setState(() {
            _splashImageUrl = response['splash_url'];
          });
          _preloadSplash(_splashImageUrl!);
        }
      }
    } catch (e) {
      // Splash resmi yüklenemezse varsayılan logo kullanılır
      print('Splash resmi yüklenemedi: $e');
    }
  }

  void _preloadSplash(String url) {
    final stream = Image.network(url).image.resolve(const ImageConfiguration());
    _imageStream = stream;
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (image, sync) {
        stream.removeListener(listener);
        if (mounted) {
          setState(() {
            _splashReady = true;
            _imageReadyAt = DateTime.now();
          });
          _scheduleNavigation();
        }
      },
      onError: (error, stackTrace) {
        stream.removeListener(listener);
        print('Splash resmi açılamadı: $error');
      },
    );
    _imageListener = listener;
    stream.addListener(listener);
  }

  @override
  void dispose() {
    if (_imageStream != null && _imageListener != null) {
      _imageStream!.removeListener(_imageListener!);
    }
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: _animationController,
          builder: (context, child) {
            return FadeTransition(
              opacity: _fadeAnimation,
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: _splashReady && _splashImageUrl != null
                    ? _buildFullScreenSplash()
                    : _buildDefaultSplash(),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildFullScreenSplash() {
    return Stack(
      children: [
        // Tam ekran splash resmi
        Positioned.fill(
          child: Image.network(
            _splashImageUrl!,
            fit: BoxFit.cover,
          ),
        ),
      ],
    );
  }

  Widget _buildDefaultSplash() {
    return Container(
      decoration: AppTheme.backgroundDecoration,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Logo
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: _loginLogoUrl != null
                    ? Image.network(
                        _loginLogoUrl!,
                        width: 80,
                        height: 80,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Image.asset(
                            'assets/icons/app_icon.png',
                            width: 80,
                            height: 80,
                            fit: BoxFit.contain,
                            errorBuilder: (context, error, stackTrace) {
                              return const Icon(
                                Icons.coffee,
                                size: 60,
                                color: AppTheme.primaryColor,
                              );
                            },
                          );
                        },
                      )
                    : Image.asset(
                        'assets/icons/app_icon.png',
                        width: 80,
                        height: 80,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return const Icon(
                            Icons.coffee,
                            size: 60,
                            color: AppTheme.primaryColor,
                          );
                        },
                      ),
              ),
            ),

            const SizedBox(height: 30),

            // App Name
            Text(
              AppConstants.appName,
              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                fontSize: 36,
                letterSpacing: 2,
              ),
            ),

            const SizedBox(height: 10),

            // Subtitle
            Text(
              context.t('Sadakat Programı'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppTheme.mutedColor,
                fontWeight: FontWeight.w400,
              ),
            ),

            const SizedBox(height: 50),

            // Loading indicator
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryColor),
            ),
          ],
        ),
      ),
    );
  }
}
