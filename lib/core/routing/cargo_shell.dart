import 'package:cargo_mobile/app/demo_controller.dart';
import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class CargoShell extends ConsumerWidget {
  const CargoShell({required this.child, super.key});

  final Widget child;

  static const _locations = [
    '/map',
    '/reservations',
    '/cargo',
    '/wallet',
    '/profile',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    final currentIndex = _indexForPath(path);
    return Scaffold(
      body: child,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: Color(0xFFE7ECEF))),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 72,
            child: Row(
              children: [
                _NavItem(
                  label: 'Harita',
                  icon: Icons.map_outlined,
                  selectedIcon: Icons.map_rounded,
                  selected: currentIndex == 0,
                  onTap: () => _go(context, 0),
                ),
                _NavItem(
                  label: 'Rezervasyonlar',
                  icon: Icons.calendar_month_outlined,
                  selectedIcon: Icons.calendar_month_rounded,
                  selected: currentIndex == 1,
                  onTap: () => _go(context, 1),
                ),
                Expanded(
                  child: Semantics(
                    button: true,
                    label: 'CarGo',
                    selected: currentIndex == 2,
                    child: InkResponse(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        final demo = ref.read(demoFlowProvider);
                        if (demo.isRentalActive) {
                          context.push('/rental/active');
                        } else if (demo.hasActiveReservation) {
                          context.push('/vehicle-access');
                        } else {
                          context.go('/map');
                        }
                      },
                      radius: 34,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            width: 39,
                            height: 34,
                            decoration: BoxDecoration(
                              color: currentIndex == 2
                                  ? AppColors.primary
                                  : AppColors.accentLight,
                              borderRadius: BorderRadius.circular(13),
                            ),
                            child: Icon(
                              Icons.directions_car_filled_rounded,
                              color: currentIndex == 2
                                  ? Colors.white
                                  : AppColors.primary,
                              size: 21,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'CarGo',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: currentIndex == 2
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                _NavItem(
                  label: 'Cüzdan',
                  icon: Icons.account_balance_wallet_outlined,
                  selectedIcon: Icons.account_balance_wallet_rounded,
                  selected: currentIndex == 3,
                  onTap: () => _go(context, 3),
                ),
                _NavItem(
                  label: 'Profil',
                  icon: Icons.person_outline_rounded,
                  selectedIcon: Icons.person_rounded,
                  selected: currentIndex == 4,
                  onTap: () => _go(context, 4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  int _indexForPath(String path) {
    if (path.startsWith('/reservations')) return 1;
    if (path.startsWith('/cargo')) return 2;
    if (path.startsWith('/wallet')) return 3;
    if (path.startsWith('/profile')) return 4;
    return 0;
  }

  void _go(BuildContext context, int index) {
    HapticFeedback.selectionClick();
    if (index == 2) return;
    context.go(_locations[index]);
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkResponse(
          onTap: onTap,
          radius: 34,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? selectedIcon : icon,
                size: 23,
                color: selected ? AppColors.primary : AppColors.textSecondary,
              ),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
