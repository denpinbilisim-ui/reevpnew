import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/auth_service.dart';
import '../services/api_service.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';
import '../utils/app_constants.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/cart_button.dart';
import '../widgets/custom_button.dart';
import '../widgets/qr_fab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _dashboardData;
  bool _isLoading = true;
  bool _hasError = false;
  List<Map<String, dynamic>> _purchaseHistory = [];
  bool _isLoadingPurchaseHistory = false;
  List<Map<String, dynamic>> _activeSurveys = [];
  bool _isLoadingSurveys = false;
  List<Map<String, dynamic>> _topProducts = [];
  bool _isLoadingTopProducts = false;
  List<Map<String, dynamic>> _announcements = [];
  int _announcementIndex = 0;
  List<Map<String, dynamic>> _allAnnouncements = [];
  int _unreadAnnouncementCount = 0;
  List<Map<String, dynamic>> _news = [];
  bool _isLoadingNews = false;

  @override
  void initState() {
    super.initState();
    // Defer the data loading to after the widget is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadDashboardData();
    });
  }

  Future<void> _loadDashboardData() async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      // Check if user is authenticated and has user data
      print('Dashboard - isAuthenticated: ${authService.isAuthenticated}');
      print('Dashboard - user: ${authService.user}');

      if (!authService.isAuthenticated || authService.user == null) {
        print('Dashboard - User not authenticated, redirecting to login');
        if (mounted) {
          Future.delayed(Duration.zero, () {
            if (mounted) {
              Navigator.of(context).pushReplacementNamed('/login');
            }
          });
        }
        return;
      }

      final userId = authService.user!['id'];
      print('Dashboard - userId: $userId');

      if (userId == null) {
        print('Dashboard - User ID is null, redirecting to login');
        if (mounted) {
          Future.delayed(Duration.zero, () {
            if (mounted) {
              Navigator.of(context).pushReplacementNamed('/login');
            }
          });
        }
        return;
      }

      final response = await apiService.get(
        '${AppConstants.dashboardEndpoint}?user_id=$userId',
        headers: authService.getAuthHeaders(),
      );

      print('Dashboard API response: $response');

      if (mounted) {
        setState(() {
          _dashboardData = response;
          _isLoading = false;
          _hasError = response['success'] == false;
        });

        // Debug: Log most favorite product data
        print('Most favorite product: ${response['most_favorite_product']}');
        print(
            'Most favorite product is null: ${response['most_favorite_product'] == null}');
        print('Dashboard data keys: ${response.keys.toList()}');

        // Update user data in AuthService if dashboard API returned user info
        if (response['success'] == true && response['user'] != null) {
          authService.updateUser(response['user']);
        }

        // Load purchase history for rating
        _loadPurchaseHistory();

        // Load active surveys
        _loadActiveSurveys();

        // Load top selling products
        _loadTopProducts();

        // Check for admin announcements (popup on home page)
        _loadAnnouncements();

        // Load "Bizden Haberler" section
        _loadNews();
      }
    } catch (e) {
      print('Dashboard error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _hasError = _dashboardData == null;
        });
        if (_dashboardData != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LocaleService.translate(
                  'Bilgiler güncellenemedi. Bağlantınızı kontrol edip tekrar deneyin.')),
            ),
          );
        }
      }
    }
  }

  Future<void> _loadPurchaseHistory() async {
    if (_isLoadingPurchaseHistory) return;
    
    setState(() => _isLoadingPurchaseHistory = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      if (!authService.isAuthenticated || authService.user == null) {
        return;
      }

      final userId = authService.user!['id'];
      if (userId == null) return;

      final response = await apiService.getPurchaseHistory(
        userId: userId.toString(),
        headers: authService.getAuthHeaders(),
      );

      if (mounted && response['success'] == true) {
        setState(() {
          _purchaseHistory = List<Map<String, dynamic>>.from(
            response['purchases'] ?? []
          );
        });
      }
    } catch (e) {
      print('Purchase history error: $e');
      // Don't show error to user for purchase history as it's not critical
    } finally {
      if (mounted) {
        setState(() => _isLoadingPurchaseHistory = false);
      }
    }
  }

  Future<void> _loadTopProducts() async {
    if (_isLoadingTopProducts) return;

    setState(() => _isLoadingTopProducts = true);

    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final response = await apiService.getTopProducts();

      if (mounted && response['success'] == true) {
        setState(() {
          _topProducts = List<Map<String, dynamic>>.from(
            response['products'] ?? []
          );
        });
      }
    } catch (e) {
      print('Top products error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingTopProducts = false);
      }
    }
  }

  Future<void> _loadActiveSurveys() async {
    if (_isLoadingSurveys) return;
    
    setState(() => _isLoadingSurveys = true);

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      if (!authService.isAuthenticated || authService.user == null) {
        return;
      }

      final response = await apiService.get(
        AppConstants.activeSurveysEndpoint,
        headers: authService.getAuthHeaders(),
      );

      if (mounted && response['success'] == true) {
        setState(() {
          _activeSurveys = List<Map<String, dynamic>>.from(
            response['surveys'] ?? []
          );
        });
      }
    } catch (e) {
      print('Active surveys error: $e');
      if (mounted && e.toString().contains('Token süresi dolmuş')) {
        // Token expired, user needs to log in again
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Oturum süresi dolmuş. Lütfen tekrar giriş yapın.')),
            backgroundColor: Colors.orange,
            persist: false,
            action: SnackBarAction(
              label: LocaleService.translate('Giriş Yap'),
              textColor: Colors.white,
              onPressed: () {
                final authService = Provider.of<AuthService>(context, listen: false);
                authService.logout();
                Navigator.of(context).pushReplacementNamed('/login');
              },
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingSurveys = false);
      }
    }
  }

  Future<void> _loadAnnouncements({bool showPopup = true}) async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      final userId = authService.user?['id'];
      if (userId == null) return;

      final response = await apiService.getAnnouncements(
        userId: userId.toString(),
        headers: authService.getAuthHeaders(),
      );

      if (mounted && response['success'] == true) {
        final list = List<Map<String, dynamic>>.from(
          response['announcements'] ?? [],
        );
        setState(() {
          _allAnnouncements = list;
          _unreadAnnouncementCount =
              list.where((a) => a['is_viewed'] != true).length;
          if (showPopup) {
            _announcements =
                list.where((a) => a['is_viewed'] != true).toList();
            _announcementIndex = 0;
          }
        });
        if (showPopup && _announcements.isNotEmpty) {
          _showNextAnnouncement();
        }
      }
    } catch (e) {
      print('Announcements error: $e');
    }
  }

  Future<void> _loadNews() async {
    if (_isLoadingNews) return;
    setState(() => _isLoadingNews = true);
    try {
      final apiService = Provider.of<ApiService>(context, listen: false);
      final response = await apiService.getNews();
      if (mounted && response['success'] == true) {
        setState(() {
          _news = List<Map<String, dynamic>>.from(response['news'] ?? []);
        });
      }
    } catch (e) {
      print('News error: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoadingNews = false);
      }
    }
  }

  void _performNewsAction(Map<String, dynamic> news) {
    final actionType = news['action_type']?.toString() ?? 'none';
    final actionValue = news['action_value']?.toString() ?? '';
    if (actionType == 'page' && actionValue.isNotEmpty) {
      Navigator.of(context).pushNamed(actionValue);
    } else if (actionType == 'url' && actionValue.isNotEmpty) {
      final uri = Uri.tryParse(actionValue);
      if (uri != null) {
        launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Widget _buildNewsSection() {
    if (_isLoadingNews) {
      return Column(
        children: [
          _buildSectionHeader(context.t('Bizden Haberler')),
          _buildSkeletonBox(height: 180, radius: AppTheme.radiusMd),
        ],
      );
    }
    if (_news.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        _buildSectionHeader(context.t('Bizden Haberler')),
        for (final news in _news) ...[
          _buildNewsCard(news),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildNewsCard(Map<String, dynamic> news) {
    final textTheme = Theme.of(context).textTheme;
    final imageUrls = (news['image_urls'] as List?)
            ?.map((e) => e.toString())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];
    if (imageUrls.isEmpty &&
        (news['image_url']?.toString() ?? '').isNotEmpty) {
      imageUrls.add(news['image_url'].toString());
    }
    final actionType = news['action_type']?.toString() ?? 'none';
    final hasAction = actionType == 'page' || actionType == 'url';
    final title = news['title']?.toString() ?? '';

    return Material(
      color: AppTheme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: const BorderSide(color: AppTheme.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: hasAction ? () => _performNewsAction(news) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrls.isNotEmpty)
              _NewsImageGallery(imageUrls: imageUrls),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title.isNotEmpty)
                    Text(
                      title,
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                  if (title.isNotEmpty) const SizedBox(height: 6),
                  Text(
                    news['body']?.toString() ?? '',
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodyMedium?.copyWith(
                        color: AppTheme.mutedColor, fontSize: 13),
                  ),
                  if (hasAction) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          context.t(actionType == 'url'
                              ? 'Siteye Git'
                              : 'İncele'),
                          style: textTheme.labelLarge?.copyWith(
                            color: AppTheme.primaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_ios_rounded,
                            size: 12, color: AppTheme.primaryColor),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showNextAnnouncement() {
    if (!mounted || _announcementIndex >= _announcements.length) return;
    final ann = _announcements[_announcementIndex];

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _buildAnnouncementDialog(
        dialogContext,
        ann,
        onClose: _closeAnnouncement,
        onAction: _handleAnnouncementAction,
      ),
    );
  }

  Future<void> _markAnnouncementViewed(Map<String, dynamic> ann) async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);
      final userId = authService.user?['id'];
      if (userId == null) return;

      await apiService.dismissAnnouncement(
        announcementId: ann['id'] as int,
        userId: userId.toString(),
        headers: authService.getAuthHeaders(),
      );
    } catch (e) {
      print('Announcement dismiss error: $e');
    }
  }

  void _closeAnnouncement(
      BuildContext dialogContext, Map<String, dynamic> ann) {
    Navigator.of(dialogContext).pop();
    _announcementIndex++;
    _markAnnouncementViewed(ann);
    _showNextAnnouncement();
  }

  void _handleAnnouncementAction(
      BuildContext dialogContext, Map<String, dynamic> ann) {
    Navigator.of(dialogContext).pop();
    _announcementIndex++;
    _markAnnouncementViewed(ann);
    _showNextAnnouncement();
    _performAnnouncementAction(ann);
  }

  Future<void> _performAnnouncementAction(Map<String, dynamic> ann) async {
    final actionType = ann['action_type']?.toString() ?? 'none';
    final actionValue = ann['action_value']?.toString() ?? '';

    if (actionType == 'page' && actionValue.isNotEmpty) {
      Navigator.of(context).pushNamed(actionValue);
    } else if (actionType == 'url' && actionValue.isNotEmpty) {
      final uri = Uri.tryParse(actionValue);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Widget _buildAnnouncementDialog(
    BuildContext dialogContext,
    Map<String, dynamic> ann, {
    required void Function(BuildContext, Map<String, dynamic>) onClose,
    required void Function(BuildContext, Map<String, dynamic>) onAction,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final imageUrl = ann['image_url']?.toString() ?? '';
    final actionType = ann['action_type']?.toString() ?? 'none';
    final hasAction = actionType == 'page' || actionType == 'url';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360),
        child: Stack(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (imageUrl.isNotEmpty)
                  Image.network(
                    imageUrl,
                    width: double.infinity,
                    height: 180,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const SizedBox(
                        height: 180,
                        child: Center(child: CircularProgressIndicator()),
                      );
                    },
                  ),
                Padding(
                  padding: EdgeInsets.fromLTRB(
                      20, 16, 20, hasAction ? 8 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ann['title']?.toString() ?? '',
                        style: textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        ann['body']?.toString() ?? '',
                        style: textTheme.bodyMedium
                            ?.copyWith(color: AppTheme.mutedColor),
                      ),
                    ],
                  ),
                ),
                if (hasAction)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => onAction(dialogContext, ann),
                        child: Text(dialogContext.t(actionType == 'url'
                            ? 'Siteye Git'
                            : 'İncele')),
                      ),
                    ),
                  ),
              ],
            ),
            Positioned(
              top: 4,
              right: 4,
              child: IconButton(
                onPressed: () => onClose(dialogContext, ann),
                icon: const Icon(Icons.close),
                style: IconButton.styleFrom(
                  backgroundColor: Colors.black45,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationBell() {
    return Tooltip(
      message: context.t('Bildirimler'),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: _showAnnouncementsSheet,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Center(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(
                    width: 44,
                    height: 44,
                    child: Icon(Icons.notifications_outlined,
                        color: AppTheme.primaryColor, size: 22),
                  ),
                ),
              ),
              if (_unreadAnnouncementCount > 0)
                Positioned(
                  top: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 4, vertical: 2),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    decoration: const BoxDecoration(
                      color: AppTheme.accentColor,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '$_unreadAnnouncementCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAnnouncementsSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) => _buildAnnouncementsSheet(sheetContext),
    );
  }

  Widget _buildAnnouncementsSheet(BuildContext sheetContext) {
    return StatefulBuilder(
      builder: (context, setSheetState) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.t('Bildirimler'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: _allAnnouncements.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(40),
                        child: Center(
                            child: Text(context.t('Henüz bildirim yok'))),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        itemCount: _allAnnouncements.length,
                        separatorBuilder: (_, __) =>
                            const Divider(height: 1),
                        itemBuilder: (context, index) =>
                            _buildAnnouncementTile(
                                _allAnnouncements[index], setSheetState),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAnnouncementTile(
      Map<String, dynamic> ann, StateSetter setSheetState) {
    final isViewed = ann['is_viewed'] == true;
    final createdAt = ann['created_at']?.toString() ?? '';
    String dateText = '';
    if (createdAt.isNotEmpty) {
      try {
        dateText = DateFormat('dd.MM.yyyy')
            .format(DateTime.parse(createdAt).toLocal());
      } catch (_) {}
    }

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: isViewed ? AppTheme.cardBorder : AppTheme.accentSoft,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.notifications_outlined,
          size: 20,
          color: isViewed ? AppTheme.mutedColor : AppTheme.primaryColor,
        ),
      ),
      title: Text(
        ann['title']?.toString() ?? '',
        style: TextStyle(
          fontWeight: isViewed ? FontWeight.w500 : FontWeight.w700,
        ),
      ),
      subtitle: Text(
        ann['body']?.toString() ?? '',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 12),
      ),
      trailing: dateText.isNotEmpty
          ? Text(
              dateText,
              style: const TextStyle(
                  fontSize: 11, color: AppTheme.mutedColor),
            )
          : null,
      onTap: () => _openAnnouncementFromList(ann, setSheetState),
    );
  }

  void _openAnnouncementFromList(
      Map<String, dynamic> ann, StateSetter setSheetState) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => _buildAnnouncementDialog(
        dialogContext,
        ann,
        onClose: (ctx, a) {
          Navigator.of(ctx).pop();
          _onListAnnouncementViewed(a, setSheetState);
        },
        onAction: (ctx, a) {
          Navigator.of(ctx).pop();
          _onListAnnouncementViewed(a, setSheetState);
          _performAnnouncementAction(a);
        },
      ),
    );
  }

  void _onListAnnouncementViewed(
      Map<String, dynamic> ann, StateSetter setSheetState) {
    _markAnnouncementViewed(ann);
    if (ann['is_viewed'] != true) {
      ann['is_viewed'] = true;
      setState(() {
        if (_unreadAnnouncementCount > 0) _unreadAnnouncementCount--;
      });
      setSheetState(() {});
    }
  }

  String _formatPoints(dynamic value) {
    final number = value is num ? value : num.tryParse('$value') ?? 0;
    return NumberFormat.decimalPattern('tr').format(number);
  }

  String _initials(String name) {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return (first + last).toUpperCase();
  }

  void _retry() {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _loadDashboardData();
  }

  @override
  Widget build(BuildContext context) {
    final authService = Provider.of<AuthService>(context);
    final name = (_dashboardData?['user']?['name'] ??
            authService.user?['name'] ??
            context.t('Kullanıcı'))
        .toString();
    final points = _dashboardData?['user']?['points'] ??
        authService.user?['points'] ??
        0;
    final branch = _dashboardData?['most_visited_branch'];
    final product = _dashboardData?['most_favorite_product'];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? _buildSkeleton()
            : RefreshIndicator(
                color: AppTheme.primaryColor,
                onRefresh: _loadDashboardData,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                  children: [
                    _buildHeader(name),
                    if (_hasError)
                      _buildErrorState()
                    else ...[
                      const SizedBox(height: 24),
                      _buildPointsHero(points),
                      _buildTopProductsSection(),
                      _buildNewsSection(),
                      if (branch != null || product != null) ...[
                        _buildSectionHeader(context.t('Senin için')),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (branch != null)
                                Expanded(child: _buildBranchCard(branch)),
                              if (branch != null && product != null)
                                const SizedBox(width: 12),
                              if (product != null)
                                Expanded(
                                    child: _buildFavoriteProductCard(product)),
                            ],
                          ),
                        ),
                      ],
                      _buildSectionHeader(context.t('Anketler')),
                      _buildSurveyTile(),
                      _buildSectionHeader(
                        context.t('İçeceğini puanla'),
                        trailing: _isLoadingPurchaseHistory
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : IconButton(
                                onPressed: _loadPurchaseHistory,
                                tooltip: context.t('Yenile'),
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.refresh_rounded,
                                    color: AppTheme.mutedColor, size: 20),
                              ),
                      ),
                      _buildRatingSection(),
                    ],
                  ],
                ),
              ),
      ),
      floatingActionButton: const QrFab(),
      bottomNavigationBar: const AppBottomNav(currentIndex: AppBottomNav.home),
    );
  }

  Widget _buildHeader(String name) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t('Merhaba,'),
                style:
                    textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.headlineMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _buildNotificationBell(),
        const SizedBox(width: 12),
        CartButton(
          tooltip: context.t('Mağaza'),
          onTap: () => Navigator.of(context).pushNamed('/shop'),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: context.t('Profil'),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () => Navigator.of(context).pushNamed('/profile'),
            child: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: AppTheme.accentSoft,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initials(name),
                style: textTheme.labelLarge
                    ?.copyWith(color: AppTheme.primaryColor),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPointsHero(dynamic points) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.t('Puan bakiyeniz'),
          style: textTheme.bodyMedium?.copyWith(
            color: AppTheme.mutedColor,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatPoints(points),
                  style: textTheme.headlineLarge?.copyWith(
                    fontSize: 48,
                    height: 1.1,
                    letterSpacing: -1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.star_rounded,
                color: AppTheme.accentColor, size: 30),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStat(
                context.t('Bu ay kazanılan'),
                context.t('+{points} puan',
                    {'points': _formatPoints(_dashboardData?['monthly_points'] ?? 0)}),
              ),
            ),
            Expanded(
              child: _buildStat(
                context.t('Toplam işlem'),
                _formatPoints(_dashboardData?['total_transactions'] ?? 0),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        const Divider(height: 1, thickness: 1, color: AppTheme.cardBorder),
      ],
    );
  }

  Widget _buildStat(String label, String value) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: textTheme.titleMedium),
      ],
    );
  }

  Widget _buildSectionHeader(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(top: 28, bottom: 12),
      child: SizedBox(
        height: 32,
        child: Row(
          children: [
            Expanded(
              child: Text(title,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            if (trailing != null) trailing,
          ],
        ),
      ),
    );
  }

  Widget _buildIconCircle(IconData icon) {
    return Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        color: AppTheme.accentSoft,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: AppTheme.primaryColor, size: 20),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String label,
    required String title,
    String? subtitle,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildIconCircle(icon),
          const SizedBox(height: 12),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(fontSize: 15),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _buildBranchCard(Map<String, dynamic> branch) {
    return _buildInfoCard(
      icon: Icons.storefront_outlined,
      label: context.t('En çok ziyaret'),
      title: branch['name'] ?? context.t('Bilinmeyen Şube'),
      subtitle: context.t('{count} ziyaret',
          {'count': '${branch['visit_count']}'}),
    );
  }

  Widget _buildFavoriteProductCard(Map<String, dynamic> product) {
    final suggested = product['is_suggested'] == true;
    final points = product['points_required'] ?? product['points'] ?? 0;
    return _buildInfoCard(
      icon: Icons.favorite_border_rounded,
      label: suggested ? context.t('Önerilen') : context.t('En sevilen ürün'),
      title: product['name'] ?? context.t('Bilinmeyen Ürün'),
      subtitle: suggested
          ? context.t('Size özel · {points} puan', {'points': '$points'})
          : context.t('{count} kez · {points} puan',
              {'count': '${product['redemption_count']}', 'points': '$points'}),
    );
  }

  Widget _buildSurveyTile() {
    final textTheme = Theme.of(context).textTheme;
    final hasSurveys = _activeSurveys.isNotEmpty;
    return Material(
      color: AppTheme.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: const BorderSide(color: AppTheme.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          if (hasSurveys) {
            _showSurveyDialog(_activeSurveys.first);
          } else if (!_isLoadingSurveys) {
            _loadActiveSurveys();
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _buildIconCircle(Icons.poll_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.t('Deneyimini değerlendir'),
                      style: textTheme.titleMedium?.copyWith(fontSize: 15),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasSurveys
                          ? context.t('{count} aktif anket',
                              {'count': '${_activeSurveys.length}'})
                          : context.t('Şu anda aktif anket yok'),
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (_isLoadingSurveys)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(
                  hasSurveys
                      ? Icons.chevron_right_rounded
                      : Icons.refresh_rounded,
                  color: AppTheme.mutedColor,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopProductsSection() {
    if (_isLoadingTopProducts) {
      return Column(
        children: [
          _buildSectionHeader(context.t('Favori Ürünlerimiz')),
          _buildSkeletonBox(height: 148, radius: AppTheme.radiusMd),
        ],
      );
    }
    if (_topProducts.isEmpty) return const SizedBox.shrink();

    return Column(
      children: [
        _buildSectionHeader(context.t('Favori Ürünlerimiz')),
        SizedBox(
          height: 146,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _topProducts.length,
            separatorBuilder: (context, index) => const SizedBox(width: 18),
            itemBuilder: (context, index) =>
                _buildTopProductItem(_topProducts[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildTopProductItem(Map<String, dynamic> product) {
    const placeholder = Icon(Icons.local_cafe_outlined,
        color: Colors.white, size: 30);

    final image = ClipOval(
      child: product['image_url'] != null
          ? Image.network(
              product['image_url'],
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return const Center(child: placeholder);
              },
              errorBuilder: (context, error, stackTrace) =>
                  const Center(child: placeholder),
            )
          : const Center(child: placeholder),
    );

    return SizedBox(
      width: 100,
      child: Column(
        children: [
          GestureDetector(
            onTap: () => _showProductImageDialog(product),
            child: Container(
              width: 96,
              height: 96,
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(
                color: AppTheme.primaryColor,
                shape: BoxShape.circle,
              ),
              child: image,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product['name'] ?? context.t('Ürün'),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
          ),
        ],
      ),
    );
  }

  void _showProductImageDialog(Map<String, dynamic> product) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: product['image_url'] != null
                        ? Image.network(
                            product['image_url'],
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                              color: AppTheme.primaryColor,
                              child: const Icon(Icons.local_cafe_outlined,
                                  color: Colors.white, size: 64),
                            ),
                          )
                        : Container(
                            color: AppTheme.primaryColor,
                            child: const Icon(Icons.local_cafe_outlined,
                                color: Colors.white, size: 64),
                          ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                product['name'] ?? context.t('Ürün'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                    ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRatingSection() {
    if (_purchaseHistory.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: AppTheme.cardDecoration,
        child: Text(
          _isLoadingPurchaseHistory
              ? context.t('Yükleniyor...')
              : context.t('Henüz puanlanacak ürün yok.'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    return SizedBox(
      height: 176,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        itemCount: _purchaseHistory.length,
        separatorBuilder: (context, index) => const SizedBox(width: 12),
        itemBuilder: (context, index) =>
            _buildRatingProductCard(_purchaseHistory[index]),
      ),
    );
  }

  Widget _buildRatingProductCard(Map<String, dynamic> product) {
    final textTheme = Theme.of(context).textTheme;
    final bool hasRating = product['user_rating'] != null;
    final int userRating = product['user_rating'] ?? 0;
    const placeholder = Icon(Icons.local_cafe_outlined,
        color: AppTheme.primaryColor, size: 24);

    return Container(
      width: 144,
      padding: const EdgeInsets.all(12),
      decoration: AppTheme.cardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: Container(
              width: double.infinity,
              height: 56,
              color: AppTheme.accentSoft,
              child: product['image_url'] != null
                  ? Image.network(
                      product['image_url'],
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) =>
                          placeholder,
                    )
                  : placeholder,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            product['name'] ?? context.t('Ürün'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          if (product['purchase_date'] != null)
            Text(_formatDate(product['purchase_date']),
                style: textTheme.bodySmall),
          const Spacer(),
          if (hasRating)
            Row(
              children: List.generate(5, (starIndex) {
                return Icon(
                  starIndex < userRating
                      ? Icons.star_rounded
                      : Icons.star_outline_rounded,
                  color: AppTheme.accentColor,
                  size: 18,
                );
              }),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => _showRatingDialog(product),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: textTheme.labelLarge?.copyWith(fontSize: 13),
                ),
                child: Text(context.t('Puanla')),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeletonBox({double? width, required double height, double radius = AppTheme.radiusSm}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppTheme.accentSoft,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _buildSkeletonBox(width: 160, height: 44),
        ),
        const SizedBox(height: 32),
        Align(
          alignment: Alignment.centerLeft,
          child: _buildSkeletonBox(width: 200, height: 56),
        ),
        const SizedBox(height: 16),
        _buildSkeletonBox(height: 40),
        const SizedBox(height: 48),
        Row(
          children: [
            Expanded(
              child: _buildSkeletonBox(
                  height: 140, radius: AppTheme.radiusMd),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildSkeletonBox(
                  height: 140, radius: AppTheme.radiusMd),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _buildSkeletonBox(height: 72, radius: AppTheme.radiusMd),
      ],
    );
  }

  Widget _buildErrorState() {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 72),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppTheme.dangerSoft,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.error_outline_rounded,
                color: AppTheme.dangerColor),
          ),
          const SizedBox(height: 16),
          Text(context.t('Bilgiler yüklenemedi'), style: textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            context.t('İnternet bağlantınızı kontrol edip tekrar deneyin.'),
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: AppTheme.mutedColor),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _retry,
            child: Text(context.t('Tekrar dene')),
          ),
        ],
      ),
    );
  }

  void _showSurveyDialog(Map<String, dynamic> survey) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppTheme.accentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.poll_outlined,
                  color: AppTheme.primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                survey['title'] ?? context.t('Anket'),
                style: Theme.of(context).textTheme.titleLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                survey['description'] ?? context.t('Görüşlerinizi paylaşın'),
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppTheme.mutedColor),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(context.t('İptal')),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CustomButton(
                      text: context.t('Başla'),
                      onPressed: () {
                        Navigator.of(context).pop();
                        Navigator.of(context).pushNamed('/survey', arguments: survey);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateString;
    }
  }

  void _showRatingDialog(Map<String, dynamic> product) {
    int selectedRating = 0;
    String comment = '';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTheme.radiusMd)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.t('Ürünü Puanla'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  product['name'] ?? context.t('Ürün'),
                  style: Theme.of(context)
                      .textTheme
                      .bodyLarge
                      ?.copyWith(color: AppTheme.mutedColor),
                  textAlign: TextAlign.center,
                ),
                if (product['purchase_date'] != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    context.t('Satın alma: {date}',
                        {'date': _formatDate(product['purchase_date'])}),
                    style: Theme.of(context).textTheme.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 20),
                // Star rating
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return GestureDetector(
                      onTap: () {
                        setDialogState(() {
                          selectedRating = index + 1;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Icon(
                          index < selectedRating
                              ? Icons.star_rounded
                              : Icons.star_outline_rounded,
                          color: AppTheme.accentColor,
                          size: 36,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 20),
                // Comment field
                TextField(
                  onChanged: (value) => comment = value,
                  decoration: InputDecoration(
                    hintText: context.t('Yorumunuz (isteğe bağlı)'),
                    contentPadding: const EdgeInsets.all(12),
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(context.t('İptal')),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomButton(
                        text: context.t('Puanla'),
                        onPressed: selectedRating > 0
                            ? () => _submitRating(product, selectedRating, comment)
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitRating(Map<String, dynamic> product, int rating, String comment) async {
    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final apiService = Provider.of<ApiService>(context, listen: false);

      if (!authService.isAuthenticated || authService.user == null) {
        throw Exception('Kullanıcı girişi gerekli');
      }

      final userId = authService.user!['id'];
      if (userId == null) {
        throw Exception('Kullanıcı bilgisi eksik');
      }

      // Use redemption_id or purchase_id to uniquely identify each purchase
      final uniqueId = product['redemption_id']?.toString() ?? 
                      product['purchase_id']?.toString() ?? 
                      '${product['id']}_${product['purchase_date'] ?? DateTime.now().millisecondsSinceEpoch}';
      
      final response = await apiService.rateProduct(
        userId: userId.toString(),
        productId: product['id'].toString(),
        rating: rating,
        comment: comment.isNotEmpty ? comment : null,
        redemptionId: uniqueId,
        headers: authService.getAuthHeaders(),
      );

      if (mounted) {
        Navigator.of(context).pop();
        
        if (response['success'] == true) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(LocaleService.translate(
                  'Puanınız başarıyla kaydedildi!')),
              backgroundColor: AppTheme.successColor,
            ),
          );
          
          // Reload purchase history to get updated ratings
          _loadPurchaseHistory();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(response['error'] ??
                  LocaleService.translate('Puanlama başarısız')),
              backgroundColor: AppTheme.dangerColor,
            ),
          );
        }
      }
    } catch (e) {
      print('Rating error: $e');
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(LocaleService.translate(
                'Puanınız kaydedilemedi. Lütfen tekrar deneyin.')),
            backgroundColor: AppTheme.dangerColor,
          ),
        );
      }
    }
  }
}

/// Haber kartındaki çoklu görsel galerisi — yana kaydırılabilir, sayfa noktaları
/// aktif görseli gösterir.
class _NewsImageGallery extends StatefulWidget {
  final List<String> imageUrls;

  const _NewsImageGallery({required this.imageUrls});

  @override
  State<_NewsImageGallery> createState() => _NewsImageGalleryState();
}

class _NewsImageGalleryState extends State<_NewsImageGallery> {
  final PageController _controller = PageController();
  int _currentPage = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final urls = widget.imageUrls;
    return SizedBox(
      height: 140,
      child: Stack(
        children: [
          PageView.builder(
            controller: _controller,
            itemCount: urls.length,
            onPageChanged: (index) => setState(() => _currentPage = index),
            itemBuilder: (context, index) => Image.network(
              urls[index],
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(color: AppTheme.accentSoft),
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return Container(
                  color: AppTheme.accentSoft,
                  child: const Center(child: CircularProgressIndicator()),
                );
              },
            ),
          ),
          if (urls.length > 1)
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < urls.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: _currentPage == i ? 14 : 6,
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: _currentPage == i
                            ? Colors.white
                            : Colors.white70,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
