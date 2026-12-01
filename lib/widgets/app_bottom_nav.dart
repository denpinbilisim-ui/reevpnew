import 'package:flutter/material.dart';
import '../services/locale_service.dart';
import '../utils/app_theme.dart';

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem(this.icon, this.activeIcon, this.label);
}

class AppBottomNav extends StatelessWidget {
  static const int home = 0;
  static const int campaigns = 1;
  static const int redeem = 2;
  static const int wheel = 3;
  static const int branches = 4;

  final int? currentIndex;

  const AppBottomNav({super.key, this.currentIndex});

  static const List<_NavItem> _items = [
    _NavItem(Icons.home_outlined, Icons.home_rounded, 'Ana Sayfa'),
    _NavItem(Icons.local_offer_outlined, Icons.local_offer_rounded, 'Kampanya'),
    _NavItem(Icons.card_giftcard_outlined, Icons.card_giftcard_rounded, 'Ödüller'),
    _NavItem(Icons.casino_outlined, Icons.casino_rounded, 'Çark'),
    _NavItem(Icons.storefront_outlined, Icons.storefront_rounded, 'Şubeler'),
  ];

  void _onTap(BuildContext context, int index) {
    if (index == currentIndex) return;
    final navigator = Navigator.of(context);
    switch (index) {
      case home:
        navigator.pushReplacementNamed('/dashboard');
        break;
      case campaigns:
        navigator.pushReplacementNamed('/campaigns');
        break;
      case redeem:
        navigator.pushReplacementNamed('/redeem');
        break;
      case wheel:
        navigator.pushNamed('/wheel');
        break;
      case branches:
        navigator.pushNamed('/branches');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.cardBg,
      child: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppTheme.cardBorder)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                for (var i = 0; i < _items.length; i++)
                  Expanded(
                    child: _buildItem(context, i, _items[i]),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(BuildContext context, int index, _NavItem item) {
    final selected = index == currentIndex;
    final color = selected ? AppTheme.primaryColor : AppTheme.mutedColor;
    return InkWell(
      onTap: () => _onTap(context, index),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? item.activeIcon : item.icon, color: color, size: 24),
          const SizedBox(height: 4),
          Text(
            context.t(item.label),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
          ),
        ],
      ),
    );
  }
}
