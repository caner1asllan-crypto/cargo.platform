import 'dart:async';

import 'package:cargo_mobile/app/app_config.dart';
import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

class VanIntroScreen extends StatefulWidget {
  const VanIntroScreen({super.key});

  @override
  State<VanIntroScreen> createState() => _VanIntroScreenState();
}

class _VanIntroScreenState extends State<VanIntroScreen> {
  MapboxMap? _map;
  bool _mapReady = false;
  bool _finishing = false;
  int _stage = 0;
  Timer? _fallbackTimer;

  @override
  void initState() {
    super.initState();
    _fallbackTimer = Timer(const Duration(seconds: 4), () {
      unawaited(_finish());
    });
  }

  Future<void> _onMapCreated(MapboxMap map) async {
    _map = map;
    await map.logo.updateSettings(
      LogoSettings(marginBottom: 104, marginLeft: 8),
    );
    await map.attribution.updateSettings(
      AttributionSettings(marginBottom: 96, marginRight: 8),
    );
    if (mounted) setState(() => _mapReady = true);
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData _) async {
    final map = _map;
    if (map == null) return;

    final polygonManager = await map.annotations
        .createPolygonAnnotationManager();
    await polygonManager.create(
      PolygonAnnotationOptions(
        geometry: Polygon(
          coordinates: [
            [
              Position(42.55, 38.10),
              Position(43.04, 38.18),
              Position(43.78, 38.46),
              Position(44.25, 38.86),
              Position(44.15, 39.28),
              Position(43.52, 39.54),
              Position(42.88, 39.25),
              Position(42.55, 38.10),
            ],
          ],
        ),
        fillColor: AppColors.accent.withValues(alpha: 0.26).toARGB32(),
        fillOutlineColor: AppColors.accent.toARGB32(),
      ),
    );

    if (!mounted) return;
    setState(() => _stage = 1);
    await map.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(42.9, 39.0)),
        zoom: 6.1,
      ),
      MapAnimationOptions(duration: 700, startDelay: 120),
    );
    if (!mounted) return;
    setState(() => _stage = 2);
    await map.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(43.38, 38.58)),
        zoom: 9.1,
      ),
      MapAnimationOptions(duration: 650, startDelay: 80),
    );
    if (!mounted) return;
    setState(() => _stage = 3);
    await map.flyTo(
      CameraOptions(
        center: Point(coordinates: Position(43.377, 38.501)),
        zoom: 12.7,
        pitch: 18,
      ),
      MapAnimationOptions(duration: 700, startDelay: 80),
    );
    await Future<void>.delayed(const Duration(milliseconds: 350));
    await _finish();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    _finishing = true;
    _fallbackTimer?.cancel();
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('cargo_intro_seen', true);
    } catch (_) {
      // Persistence failure must never block onboarding navigation.
    }
    if (mounted) context.go('/welcome');
  }

  @override
  void dispose() {
    _fallbackTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const labels = ['Türkiye', 'Doğu Anadolu', 'Van', 'Van şehir merkezi'];
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Stack(
        children: [
          if (!kIsWeb && AppConfig.hasMapboxToken)
            Positioned.fill(
              child: MapWidget(
                key: const ValueKey('turkey-van-intro-map'),
                viewport: CameraViewportState(
                  center: Point(coordinates: Position(35.3, 39.0)),
                  zoom: 4.6,
                ),
                styleUri: MapboxStyles.DARK,
                onMapCreated: _onMapCreated,
                onStyleLoadedListener: _onStyleLoaded,
                onMapLoadErrorListener: (_) => unawaited(_finish()),
              ),
            )
          else
            const Positioned.fill(child: _MapTokenIntroState()),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 16,
            right: 16,
            child: TextButton(
              onPressed: _finish,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Atla'),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: MediaQuery.paddingOf(context).bottom + 34,
            child: AnimatedOpacity(
              opacity: _mapReady || !AppConfig.hasMapboxToken ? 1 : 0,
              duration: const Duration(milliseconds: 350),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.90),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: const BoxDecoration(
                          color: AppColors.accentLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: AppColors.accent,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'CarGo Van’da',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 19,
                              ),
                            ),
                            const SizedBox(height: 3),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: Text(
                                labels[_stage.clamp(0, labels.length - 1)],
                                key: ValueKey(_stage),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapTokenIntroState extends StatelessWidget {
  const _MapTokenIntroState();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF102A35), Color(0xFF07171F)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.public_rounded,
                  color: AppColors.accent,
                  size: 54,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'Türkiye’den Van’a',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Canlı harita, MAPBOX_ACCESS_TOKEN verildiğinde otomatik olarak etkinleşir.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, height: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
