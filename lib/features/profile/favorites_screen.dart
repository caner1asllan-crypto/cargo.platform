import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/core/constants/app_dimensions.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vehicles = ref.watch(favoriteVehiclesProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Favoriler')),
      body: vehicles.when(
        loading: () => const AppSkeletonList(itemCount: 2, itemHeight: 180),
        error: (error, stackTrace) => AppErrorState(
          title: 'Favoriler yüklenemedi',
          message: 'Kayıtlı araçlarınızı almak için yeniden deneyin.',
          onRetry: () => ref.invalidate(favoriteVehiclesProvider),
        ),
        data: (items) {
          if (items.isEmpty) {
            return AppEmptyState(
              icon: Icons.favorite_border_rounded,
              title: 'Henüz favori aracınız yok',
              message:
                  'Beğendiğiniz araçları kaydedin, sonra kolayca yeniden bulun.',
              actionLabel: 'Araçları Keşfet',
              onAction: () => context.go('/map'),
            );
          }

          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.lg),
                itemCount: items.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacing.md),
                itemBuilder: (context, index) =>
                    _FavoriteVehicleCard(vehicle: items[index]),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FavoriteVehicleCard extends StatelessWidget {
  const _FavoriteVehicleCard({required this.vehicle});

  final Vehicle vehicle;

  @override
  Widget build(BuildContext context) {
    final price = NumberFormat.currency(
      locale: 'tr_TR',
      symbol: '₺',
      decimalDigits: 0,
    ).format(vehicle.hourlyPrice);

    return AppCard(
      onTap: () => context.push('/vehicle/${vehicle.id}'),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Stack(
            children: <Widget>[
              ClipRRect(
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.md),
                ),
                child: Image.asset(
                  vehicle.imageGallery.front,
                  height: 150,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => const SizedBox(
                    height: 150,
                    child: ColoredBox(
                      color: AppColors.surfaceMuted,
                      child: Icon(Icons.directions_car_rounded, size: 44),
                    ),
                  ),
                ),
              ),
              const Positioned(
                top: AppSpacing.sm,
                right: AppSpacing.sm,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox.square(
                    dimension: 40,
                    child: Icon(
                      Icons.favorite_rounded,
                      color: AppColors.error,
                      size: 21,
                    ),
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: AppSpacing.card,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        vehicle.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${vehicle.year} • ${vehicle.transmission.label} • ${vehicle.locationName}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text.rich(
                  TextSpan(
                    text: price,
                    style: Theme.of(context).textTheme.titleMedium,
                    children: <InlineSpan>[
                      TextSpan(
                        text: ' / saat',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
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
