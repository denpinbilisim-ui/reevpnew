import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_constants.dart';
import '../utils/app_theme.dart';

class QrFab extends StatefulWidget {
  const QrFab({super.key});

  @override
  State<QrFab> createState() => _QrFabState();
}

class _QrFabState extends State<QrFab> {
  bool _isLoading = false;

  Future<void> _generateAndShow() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    final messenger = ScaffoldMessenger.of(context);
    final authService = Provider.of<AuthService>(context, listen: false);
    final apiService = Provider.of<ApiService>(context, listen: false);

    try {
      final userId = authService.user?['id'];
      if (!authService.isAuthenticated || userId == null) {
        messenger.showSnackBar(
          SnackBar(
              content: Text(LocaleService.translate('Lütfen tekrar giriş yapın.'))),
        );
        return;
      }

      final response = await apiService.post(
        AppConstants.generateQrEndpoint,
        data: {'user_id': userId},
        headers: authService.getAuthHeaders(),
      );

      final qrData = response['qr_data']?.toString();
      if (response['success'] != true || qrData == null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(response['error']?.toString() ??
                LocaleService.translate('QR kod oluşturulamadı')),
          ),
        );
        return;
      }

      try {
        await apiService.saveCustomerQr(
          userId: userId.toString(),
          qrCode: qrData,
          qrType: 'dashboard',
          headers: authService.getAuthHeaders(),
        );
      } catch (e) {
        debugPrint('QR kod kaydetme hatası: $e');
      }

      if (mounted) showUserQrSheet(context, qrData);
    } catch (e) {
      debugPrint('QR Code generation error: $e');
      messenger.showSnackBar(
        SnackBar(
          content: Text(LocaleService.translate(
              'QR kod oluşturulamadı. Bağlantınızı kontrol edip tekrar deneyin.')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton(
      heroTag: null,
      onPressed: _generateAndShow,
      tooltip: context.t('QR kodum'),
      backgroundColor: AppTheme.primaryColor,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: const CircleBorder(),
      child: _isLoading
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            )
          : const Icon(Icons.qr_code_2_rounded, size: 28),
    );
  }
}

void showUserQrSheet(BuildContext context, String qrData) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) {
      final textTheme = Theme.of(context).textTheme;
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(context.t('QR kodunuz'), style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(
                context.t('Kasada okutarak puan kazanın'),
                style: textTheme.bodyMedium
                    ?.copyWith(color: AppTheme.mutedColor),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: QrImageView(
                  data: qrData,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.t('Kapat')),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
