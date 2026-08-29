import 'package:flutter/material.dart';

import '../constants/app_assets.dart';
import '../constants/app_dimensions.dart';

/// Displays the supplied CarGo raster logo without recreating or recolouring it.
///
/// The source artwork is square with generous internal spacing, so the default
/// wide viewport intentionally crops the outer background while preserving the
/// central mark. Set [cropArtwork] to false when the complete square is needed.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.width = 132,
    this.height = 52,
    this.cropArtwork = true,
    this.borderRadius = AppRadius.sm,
    this.semanticLabel = 'CarGo',
  });

  const BrandLogo.compact({
    super.key,
    this.width = 96,
    this.height = 38,
    this.cropArtwork = true,
    this.borderRadius = AppRadius.xs,
    this.semanticLabel = 'CarGo',
  });

  const BrandLogo.hero({
    super.key,
    this.width = 224,
    this.height = 88,
    this.cropArtwork = true,
    this.borderRadius = AppRadius.md,
    this.semanticLabel = 'CarGo',
  });

  final double width;
  final double height;
  final bool cropArtwork;
  final double borderRadius;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth = (width * devicePixelRatio).ceil();

    return Semantics(
      image: true,
      label: semanticLabel,
      child: ExcludeSemantics(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(borderRadius),
          child: Image.asset(
            AppAssets.cargoLogo,
            width: width,
            height: height,
            fit: cropArtwork ? BoxFit.cover : BoxFit.contain,
            alignment: Alignment.center,
            filterQuality: FilterQuality.medium,
            cacheWidth: cacheWidth,
            errorBuilder: (context, error, stackTrace) => SizedBox(
              width: width,
              height: height,
              child: const Center(child: Text('CarGo')),
            ),
          ),
        ),
      ),
    );
  }
}
