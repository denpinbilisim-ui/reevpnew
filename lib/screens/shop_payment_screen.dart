import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../services/locale_service.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

/// PayTR ödeme sayfasını uygulama içinde açar.
/// PayTR sonuç sayfasına yönlendiğinde true (başarılı) / false (başarısız) ile kapanır;
/// kullanıcı kendisi kapatırsa null döner.
class ShopPaymentScreen extends StatefulWidget {
  final String paymentUrl;

  const ShopPaymentScreen({super.key, required this.paymentUrl});

  @override
  State<ShopPaymentScreen> createState() => _ShopPaymentScreenState();
}

class _ShopPaymentScreenState extends State<ShopPaymentScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(NavigationDelegate(
        onNavigationRequest: (request) => _handleUrl(request.url)
            ? NavigationDecision.prevent
            : NavigationDecision.navigate,
        onPageStarted: _handleUrl,
        onPageFinished: (_) {
          if (mounted) setState(() => _isLoading = false);
        },
      ))
      ..loadRequest(Uri.parse(widget.paymentUrl));
  }

  /// Sunucumuzdaki ödeme sonuç sayfası açılıyorsa ekranı sonuçla kapatır.
  bool _handleUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.host != Uri.parse(AppConstants.baseUrl).host) {
      return false;
    }
    final bool result;
    if (uri.path == '/shop/payment/success') {
      result = true;
    } else if (uri.path == '/shop/payment/fail') {
      result = false;
    } else {
      return false;
    }
    if (!_finished && mounted) {
      _finished = true;
      Navigator.of(context).pop(result);
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('Güvenli Ödeme')),
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.close),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_isLoading)
              const Center(
                child:
                    CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
          ],
        ),
      ),
    );
  }
}
