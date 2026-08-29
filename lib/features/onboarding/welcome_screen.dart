import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/widgets/brand_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxHeight < 700;
            final verticalPadding = compact ? 16.0 : 24.0;
            final artworkHeight = compact ? 202.0 : 242.0;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                verticalPadding,
                24,
                compact ? 16 : 20,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      constraints.maxHeight -
                      verticalPadding -
                      (compact ? 16 : 20),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Hero(
                        tag: 'cargo-logo',
                        child: BrandLogo(width: 152, height: 60),
                      ),
                      SizedBox(height: compact ? 20 : 32),
                      const Spacer(),
                      _WelcomeArtwork(height: artworkHeight, compact: compact),
                      SizedBox(height: compact ? 24 : 34),
                      Text(
                        'Hoş Geldiniz',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Şehrin araçlarına tek uygulamadan ulaşın.',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      SizedBox(height: compact ? 22 : 30),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            context.push('/auth/phone');
                          },
                          child: const Text('Devam Et'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Center(
                        child: TextButton(
                          onPressed: () => context.go('/map'),
                          child: const Text('Demo haritayı keşfet'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _WelcomeArtwork extends StatelessWidget {
  const _WelcomeArtwork({required this.height, required this.compact});

  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.primary,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Stack(
        children: [
          Positioned(
            left: compact ? 20 : 28,
            top: compact ? 22 : 30,
            child: const _TrustBadge(
              icon: Icons.verified_user_outlined,
              label: 'Doğrulanmış araçlar',
            ),
          ),
          Positioned(
            right: compact ? 18 : 24,
            top: compact ? 82 : 92,
            child: const _TrustBadge(
              icon: Icons.apartment_rounded,
              label: 'Yerel firmalar',
            ),
          ),
          Positioned(
            left: compact ? 30 : 42,
            bottom: compact ? 18 : 22,
            child: Row(
              children: List.generate(3, (index) {
                return Container(
                  margin: const EdgeInsets.only(right: 7),
                  width: index == 0 ? 38 : 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: index == 0 ? AppColors.accent : Colors.white12,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Icon(
                    Icons.directions_car_filled_rounded,
                    size: 17,
                    color: index == 0 ? AppColors.primary : Colors.white54,
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustBadge extends StatelessWidget {
  const _TrustBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.accent, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
