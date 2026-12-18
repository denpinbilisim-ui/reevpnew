import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/locale_service.dart';
import '../utils/app_constants.dart';
import '../widgets/custom_text_field.dart';
import '../widgets/custom_button.dart';
import '../widgets/video_background.dart';
import '../widgets/glass_card.dart';
import 'dashboard_screen.dart';
import 'register_screen.dart';
import 'email_verification_screen.dart';
import 'forgot_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _rememberMe = false;
  String? _loginLogoUrl;
  String? _loginBgType;
  String? _loginBgUrl;
  bool _networkVideoFailed = false;

  @override
  void initState() {
    super.initState();
    _loadLoginLogo();
    _loadLoginBackground();
    _loadRememberedCredentials();
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final rememberMe = prefs.getBool(AppConstants.rememberMeKey) ?? false;
    if (rememberMe) {
      final savedEmail = prefs.getString(AppConstants.savedEmailKey) ?? '';
      final savedPassword = prefs.getString(AppConstants.savedPasswordKey) ?? '';
      if (mounted) {
        setState(() {
          _rememberMe = true;
          _emailController.text = savedEmail;
          _passwordController.text = savedPassword;
        });
      }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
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

  Future<void> _loadLoginBackground() async {
    try {
      final response = await http.get(
        Uri.parse('${AppConstants.baseUrl}${AppConstants.loginBackgroundEndpoint}'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && mounted) {
          setState(() {
            _loginBgType = data['type'];
            _loginBgUrl = data['url'];
          });
        }
      }
    } catch (e) {
      print('Login arka planı yüklenirken hata: $e');
    }
  }

  Widget _buildBackground(Widget child) {
    if (_loginBgUrl != null &&
        _loginBgType == 'video' &&
        !_networkVideoFailed) {
      return VideoBackground(
        networkUrl: _loginBgUrl,
        fallback: const _GradientFallback(),
        onFailed: () {
          if (mounted) setState(() => _networkVideoFailed = true);
        },
        child: child,
      );
    }
    if (_loginBgUrl != null && _loginBgType == 'image') {
      return _ImageBackground(url: _loginBgUrl!, child: child);
    }
    return VideoBackground(
      assetPath: 'assets/videos/login_bg.mp4',
      fallback: const _GradientFallback(),
      child: child,
    );
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final result = await authService.login(
        _emailController.text.trim(),
        _passwordController.text,
      );

      if (result['success'] == true && mounted) {
        final prefs = await SharedPreferences.getInstance();
        if (_rememberMe) {
          await prefs.setBool(AppConstants.rememberMeKey, true);
          await prefs.setString(AppConstants.savedEmailKey, _emailController.text.trim());
          await prefs.setString(AppConstants.savedPasswordKey, _passwordController.text);
        } else {
          await prefs.setBool(AppConstants.rememberMeKey, false);
          await prefs.remove(AppConstants.savedEmailKey);
          await prefs.remove(AppConstants.savedPasswordKey);
        }

        Navigator.of(context).pushReplacementNamed('/splash');
      } else if (result['needsVerification'] == true && result['userId'] != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Hesabınız henüz doğrulanmamış. Doğrulama ekranına yönlendiriliyorsunuz.')),
            backgroundColor: Colors.orange,
          ),
        );
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => EmailVerificationScreen(
              email: (result['email'] ?? _emailController.text.trim()).toString(),
              userId: result['userId'] is int
                  ? result['userId']
                  : int.parse(result['userId'].toString()),
            ),
          ),
        );
      } else if (mounted) {
        // Hesap kilitlendiyse sunucunun Türkçe mesajını (kalan süre dahil) göster
        final serverError = result['error']?.toString();
        final showServerError = result['locked'] == true &&
            serverError != null &&
            serverError.isNotEmpty;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(showServerError
                ? serverError
                : LocaleService.translate(
                    'Giriş başarısız. E-posta ve şifrenizi kontrol edin.')),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate('Hata: {error}',
                {'error': '$e'})),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _buildBackground(
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Opacity(
                  opacity: value,
                  child: Transform.translate(
                    offset: Offset(0, (1 - value) * 24),
                    child: child,
                  ),
                );
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 32),

                  // Logo and Title
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 110,
                          height: 110,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              colors: [Colors.black, Color(0xFF3A3A3A)],
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.45),
                                blurRadius: 24,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Container(
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: ClipOval(
                              child: _loginLogoUrl != null
                                  ? Image.network(
                                      _loginLogoUrl!,
                                      width: 78,
                                      height: 78,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) {
                                        return Image.asset(
                                          'assets/icons/app_icon.png',
                                          width: 78,
                                          height: 78,
                                          fit: BoxFit.contain,
                                          errorBuilder: (context, error, stackTrace) {
                                            return const Icon(
                                              Icons.local_cafe,
                                              size: 52,
                                              color: Colors.black87,
                                            );
                                          },
                                        );
                                      },
                                    )
                                  : Image.asset(
                                      'assets/icons/app_icon.png',
                                      width: 78,
                                      height: 78,
                                      fit: BoxFit.contain,
                                      errorBuilder: (context, error, stackTrace) {
                                        return const Icon(
                                          Icons.local_cafe,
                                          size: 52,
                                          color: Colors.black87,
                                        );
                                      },
                                    ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        Text(
                          context.t('Hoş Geldiniz'),
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2,
                              ),
                        ),

                        const SizedBox(height: 6),

                        Text(
                          context.t('Hesabınıza giriş yaparak devam edin'),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.white.withOpacity(0.85),
                                fontWeight: FontWeight.w400,
                              ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 36),

                  // Login Form
                  GlassCard(
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            context.t('Giriş Yap'),
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: Colors.black,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),

                          const SizedBox(height: 20),

                          CustomTextField(
                            controller: _emailController,
                            label: context.t('E-posta'),
                            prefixIcon: Icons.email_outlined,
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return LocaleService.translate('E-posta adresi gerekli');
                              }
                              if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value)) {
                                return LocaleService.translate('Geçerli bir e-posta adresi girin');
                              }
                              return null;
                            },
                          ),

                          const SizedBox(height: 16),

                          CustomTextField(
                            controller: _passwordController,
                            label: context.t('Şifre'),
                            prefixIcon: Icons.lock_outline,
                            obscureText: _obscurePassword,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                color: Colors.black54,
                              ),
                              onPressed: () {
                                setState(() => _obscurePassword = !_obscurePassword);
                              },
                            ),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return LocaleService.translate('Şifre gerekli');
                              }
                              return null;
                            },
                          ),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  setState(() => _rememberMe = !_rememberMe);
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: Checkbox(
                                        value: _rememberMe,
                                        onChanged: (value) {
                                          setState(() => _rememberMe = value ?? false);
                                        },
                                        activeColor: Colors.black,
                                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      context.t('Beni Hatırla'),
                                      style: const TextStyle(
                                        color: Colors.black87,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(
                                onPressed: () => Navigator.of(context).pushNamed('/forgot-password'),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text(
                                  context.t('Şifremi Unuttum'),
                                  style: const TextStyle(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          CustomButton(
                            text: context.t('Giriş Yap'),
                            icon: Icons.login_rounded,
                            onPressed: _isLoading ? null : _login,
                            isLoading: _isLoading,
                            gradientColors: const [Colors.black, Color(0xFF3A3A3A)],
                          ),

                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(child: Divider(color: Colors.black12)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  context.t('veya'),
                                  style: TextStyle(color: Colors.black.withOpacity(0.4), fontSize: 12),
                                ),
                              ),
                              Expanded(child: Divider(color: Colors.black12)),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // Register Link
                          Center(
                            child: TextButton(
                              onPressed: () => Navigator.of(context).pushNamed('/register'),
                              child: RichText(
                                text: TextSpan(
                                  text: context.t('Hesabınız yok mu? '),
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black87),
                                  children: [
                                    TextSpan(
                                      text: context.t('Kayıt Olun'),
                                      style: const TextStyle(
                                        color: Colors.black,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Arka plan yüklenirken/hata durumunda gösterilen koyu degrade.
class _GradientFallback extends StatelessWidget {
  const _GradientFallback();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A0A0A), Color(0xFF2B2B2B)],
        ),
      ),
    );
  }
}

/// Admin panelden gelen resim arka planı (koyu overlay ile).
class _ImageBackground extends StatelessWidget {
  final String url;
  final Widget child;

  const _ImageBackground({required this.url, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, image, loadingProgress) {
              if (loadingProgress == null) return image;
              return const _GradientFallback();
            },
            errorBuilder: (context, error, stackTrace) {
              return const _GradientFallback();
            },
          ),
        ),
        const Positioned.fill(
          child: ColoredBox(color: Color(0x99000000)),
        ),
        child,
      ],
    );
  }
}
