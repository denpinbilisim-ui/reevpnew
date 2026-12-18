import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../widgets/custom_text_field.dart';

/// Kullanıcının destek talebi oluşturduğu ekran; talepler admin paneline düşer.
class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});

  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSubmitting = false;
  bool _isLoadingTickets = true;
  List<dynamic> _tickets = const [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final authService = Provider.of<AuthService>(context, listen: false);
      final response = await apiService.getSupportRequests(
        headers: authService.getAuthHeaders(),
      );
      if (mounted) {
        setState(() {
          _tickets = (response['tickets'] as List?) ?? const [];
          _isLoadingTickets = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isLoadingTickets = false);
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final apiService = Provider.of<ApiService>(context, listen: false);
    final authService = Provider.of<AuthService>(context, listen: false);
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _isSubmitting = true);
    try {
      final response = await apiService.sendSupportRequest(
        userId: authService.user?['id'] as int,
        subject: _subjectController.text.trim(),
        message: _messageController.text.trim(),
        headers: authService.getAuthHeaders(),
      );
      messenger.showSnackBar(SnackBar(
        content: Text(response['message']?.toString() ??
            LocaleService.translate(
                'Destek talebiniz alındı. En kısa sürede dönüş yapılacaktır.')),
        backgroundColor: AppTheme.successColor,
      ));
      _subjectController.clear();
      _messageController.clear();
      _loadTickets();
    } catch (e) {
      final message = e
          .toString()
          .replaceAll('Exception: ', '')
          .replaceAll('Network error: ', '');
      messenger.showSnackBar(SnackBar(
        content: Text(LocaleService.translate(
            'Destek talebi gönderilemedi: {error}', {'error': message})),
        backgroundColor: Colors.red,
      ));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String? _required(String? value) => (value == null || value.trim().isEmpty)
      ? LocaleService.translate('Bu alan zorunludur')
      : null;

  Widget _buildTicketCard(dynamic ticket) {
    final textTheme = Theme.of(context).textTheme;
    final isRead = ticket['is_read'] == true;
    String dateText = '';
    try {
      dateText = DateFormat('dd.MM.yyyy HH:mm')
          .format(DateTime.parse(ticket['created_at'].toString()));
    } catch (_) {}

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ticket['subject']?.toString() ?? '',
                  style: textTheme.titleMedium,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (isRead ? AppTheme.successColor : Colors.orange)
                      .withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  context.t(isRead ? 'Okundu' : 'İletildi'),
                  style: TextStyle(
                    color: isRead ? AppTheme.successColor : Colors.orange,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (dateText.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(dateText, style: textTheme.bodySmall),
          ],
          const SizedBox(height: 8),
          Text(
            ticket['content']?.toString() ?? '',
            style: textTheme.bodyMedium
                ?.copyWith(color: AppTheme.mutedColor),
          ),
          for (final reply
              in (ticket['replies'] as List?) ?? const []) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.successColor.withOpacity(0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                    color: AppTheme.successColor.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.support_agent,
                          size: 14, color: AppTheme.successColor),
                      const SizedBox(width: 4),
                      Text(
                        context.t('Destek Yanıtı'),
                        style: const TextStyle(
                          color: AppTheme.successColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        _replyDate(reply),
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    reply['content']?.toString() ?? '',
                    style: textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _replyDate(dynamic reply) {
    try {
      return DateFormat('dd.MM.yyyy HH:mm')
          .format(DateTime.parse(reply['created_at'].toString()));
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 20, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back, color: Colors.black87),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(context.t('Destek Talebi'),
                          style: textTheme.headlineMedium),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    children: [
                      Text(
                        context.t(
                            'Sorununuzu veya talebinizi kısaca açıklayın. Ekibimiz en kısa sürede size dönüş yapacaktır.'),
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppTheme.mutedColor),
                      ),
                      const SizedBox(height: 20),
                      CustomTextField(
                        controller: _subjectController,
                        label: context.t('Konu'),
                        prefixIcon: Icons.subject_outlined,
                        maxLength: 150,
                        validator: _required,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _messageController,
                        label: context.t('Mesajınız'),
                        prefixIcon: Icons.chat_bubble_outline,
                        maxLines: 6,
                        maxLength: 2000,
                        validator: (value) => (value ?? '').trim().length < 10
                            ? LocaleService.translate(
                                'Lütfen mesajınızı biraz daha detaylı yazın')
                            : null,
                      ),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        onPressed: _isSubmitting ? null : _submit,
                        icon: _isSubmitting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.send_outlined, size: 18),
                        label: Text(context.t('Gönder')),
                      ),
                      const SizedBox(height: 28),
                      Divider(color: Colors.grey.shade300),
                      const SizedBox(height: 12),
                      Text(context.t('Geçmiş Taleplerim'),
                          style: textTheme.titleMedium),
                      const SizedBox(height: 12),
                      if (_isLoadingTickets)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else if (_tickets.isEmpty)
                        Text(
                          context.t('Henüz destek talebiniz yok.'),
                          style: textTheme.bodyMedium
                              ?.copyWith(color: AppTheme.mutedColor),
                        )
                      else
                        for (final ticket in _tickets)
                          _buildTicketCard(ticket),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
