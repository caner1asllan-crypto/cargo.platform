import 'dart:async';
import 'dart:convert';

import 'package:cargo_mobile/app/app_config.dart';
import 'package:cargo_mobile/core/constants/constants.dart';
import 'package:cargo_mobile/core/widgets/widgets.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:cargo_mobile/features/map/map_geometry.dart';
import 'package:cargo_mobile/features/map/map_vehicle_source_buffer.dart';
import 'package:cargo_mobile/features/map/vehicle_filter_sheet.dart';
import 'package:cargo_mobile/features/map/vehicle_marker_renderer.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' hide Size;

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  MapboxMap? _map;
  GeoJsonSource? _vehicleSource;
  late final MapVehicleSourceBuffer _sourceBuffer;
  late ViewportState _viewport;
  bool _styleReady = false;
  bool _mapLoaded = false;
  bool _showSearchArea = false;
  bool _interactionsInstalled = false;
  bool _previewOpening = false;
  String? _mapError;
  String? _selectedVehicleId;
  int _mapGeneration = 0;
  MapSearchBounds? _activeSearchBounds;

  static final _vanCenter = Point(coordinates: Position(43.377, 38.501));
  static final ViewportState _vanViewport = CameraViewportState(
    center: _vanCenter,
    zoom: 12.35,
    pitch: 16,
  );

  @override
  void initState() {
    super.initState();
    _sourceBuffer = MapVehicleSourceBuffer();
    _viewport = _vanViewport;
  }

  @override
  void dispose() {
    _sourceBuffer.detach();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vehiclesAsync = ref
        .watch(mapVehiclesProvider)
        .whenData(_vehiclesForActiveArea);
    ref.listen<AsyncValue<List<Vehicle>>>(mapVehiclesProvider, (_, next) {
      next.whenData((vehicles) {
        _sourceBuffer.stage(_vehiclesForActiveArea(vehicles));
      });
    });

    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(child: _buildMap()),
          if (!kIsWeb &&
              AppConfig.hasMapboxToken &&
              !_mapLoaded &&
              _mapError == null)
            const Positioned.fill(child: _MapLoadingState()),
          if (_mapError != null)
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.background,
                child: AppErrorState(
                  title: 'Harita yüklenemedi',
                  message:
                      'Bağlantınızı ve Mapbox erişim anahtarınızı kontrol edin.',
                  onRetry: _retryMap,
                ),
              ),
            ),
          _MapHeader(onProfileTap: () => context.go('/profile')),
          Positioned(
            right: 16,
            top: MediaQuery.paddingOf(context).top + 102,
            child: _MapControls(
              onLocate: _locateUser,
              onRecenter: _recenter,
              onFilter: _showFilterSheet,
            ),
          ),
          AnimatedPositioned(
            duration: const Duration(milliseconds: 230),
            top: _showSearchArea
                ? MediaQuery.paddingOf(context).top + 102
                : -60,
            left: 0,
            right: 0,
            child: Center(
              child: FilledButton.tonalIcon(
                onPressed: _searchCurrentArea,
                icon: const Icon(Icons.search_rounded, size: 18),
                label: const Text('Bu Bölgede Ara'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  elevation: 4,
                  shadowColor: Colors.black26,
                ),
              ),
            ),
          ),
          vehiclesAsync.when(
            data: (vehicles) => _NearbyVehiclesSheet(
              vehicles: vehicles,
              onVehicleTap: (vehicle) =>
                  _selectVehicle(vehicle, showSheet: true),
              onEmptyAction: _recenter,
            ),
            loading: () => const _NearbyVehiclesSkeleton(),
            error: (error, stackTrace) => _NearbyVehiclesError(
              onRetry: () {
                ref.invalidate(vehiclePositionsProvider);
                ref.invalidate(vehiclesProvider);
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showFilterSheet() async {
    final filter = await VehicleFilterSheet.show(
      context,
      initialFilter: ref.read(vehicleFilterProvider),
    );
    if (!mounted || filter == null) return;
    ref.read(vehicleFilterProvider.notifier).state = filter;
    setState(() => _showSearchArea = false);
  }

  Widget _buildMap() {
    if (kIsWeb) {
      return const _MapConfigurationState(
        title: 'Van araçları web görünümünde hazır',
        message:
            'Web harita sağlayıcısı etkinleştirilene kadar araçları aşağıdaki listeden güvenle keşfedebilirsiniz.',
      );
    }
    if (!AppConfig.hasMapboxToken) {
      return const _MapConfigurationState();
    }
    final generation = _mapGeneration;
    return MapWidget(
      key: ValueKey('cargo-van-map-$generation'),
      viewport: _viewport,
      styleUri: MapboxStyles.STANDARD,
      onMapCreated: (map) => _onMapCreated(map, generation),
      onStyleLoadedListener: (event) => _onStyleLoaded(event, generation),
      onMapLoadedListener: (_) {
        if (mounted && generation == _mapGeneration) {
          setState(() => _mapLoaded = true);
        }
      },
      onMapLoadErrorListener: (_) {
        if (mounted && generation == _mapGeneration) {
          setState(() => _mapError = 'map-load-error');
        }
      },
      onScrollListener: (_) {
        _markSearchAreaReady(generation);
      },
      onZoomListener: (_) {
        _markSearchAreaReady(generation);
      },
    );
  }

  void _markSearchAreaReady(int generation) {
    if (mounted && generation == _mapGeneration && !_showSearchArea) {
      setState(() => _showSearchArea = true);
    }
  }

  Future<void> _onMapCreated(MapboxMap map, int generation) async {
    if (generation != _mapGeneration) return;
    _map = map;
    await map.attribution.updateSettings(
      AttributionSettings(marginBottom: 150, marginRight: 8),
    );
    await map.logo.updateSettings(
      LogoSettings(marginBottom: 150, marginLeft: 8),
    );
    await map.compass.updateSettings(CompassSettings(enabled: false));
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData _, int generation) async {
    final map = _map;
    if (map == null || generation != _mapGeneration) return;
    try {
      _styleReady = true;
      final latestVehicles =
          ref.read(mapVehiclesProvider).asData?.value ?? const <Vehicle>[];
      _sourceBuffer.stage(_vehiclesForActiveArea(latestVehicles));
      await _installServiceArea(map);
      if (generation != _mapGeneration) return;
      await _installVehicleLayers(map, generation);
    } catch (_) {
      if (mounted && generation == _mapGeneration) {
        setState(() => _mapError = 'style-load-error');
      }
    }
  }

  Future<void> _installServiceArea(MapboxMap map) async {
    if (!await map.style.styleSourceExists('cargo-service-area')) {
      await map.style.addSource(
        GeoJsonSource(
          id: 'cargo-service-area',
          data: jsonEncode(vanServiceAreaGeoJson()),
        ),
      );
    }
    if (!await map.style.styleLayerExists('cargo-service-area-fill')) {
      await map.style.addStyleLayer(
        jsonEncode(<String, Object>{
          'id': 'cargo-service-area-fill',
          'type': 'fill',
          'source': 'cargo-service-area',
          'paint': <String, Object>{
            'fill-color': '#18B981',
            'fill-opacity': 0.16,
            'fill-outline-color': '#18B981',
          },
        }),
        null,
      );
    }
  }

  Future<void> _installVehicleLayers(MapboxMap map, int generation) async {
    await _installMarkerImages(map);
    if (generation != _mapGeneration) return;
    _vehicleSource = GeoJsonSource(
      id: 'cargo-vehicles',
      data: _vehicleGeoJson(_sourceBuffer.latest),
      cluster: true,
      clusterRadius: 48,
      clusterMaxZoom: 11.5,
      generateId: false,
    );
    if (!await map.style.styleSourceExists('cargo-vehicles')) {
      await map.style.addSource(_vehicleSource!);
    }

    if (!await map.style.styleLayerExists('cargo-vehicle-clusters')) {
      await map.style.addLayer(
        CircleLayer(
          id: 'cargo-vehicle-clusters',
          sourceId: 'cargo-vehicles',
          filter: <Object>['has', 'point_count'],
          circleColor: AppColors.primary.toARGB32(),
          circleRadiusExpression: <Object>[
            'step',
            <Object>['get', 'point_count'],
            18,
            10,
            22,
            40,
            27,
          ],
          circleStrokeColor: Colors.white.toARGB32(),
          circleStrokeWidth: 3,
        ),
      );
    }
    if (!await map.style.styleLayerExists('cargo-vehicle-cluster-count')) {
      await map.style.addLayer(
        SymbolLayer(
          id: 'cargo-vehicle-cluster-count',
          sourceId: 'cargo-vehicles',
          filter: <Object>['has', 'point_count'],
          textFieldExpression: <Object>['get', 'point_count_abbreviated'],
          textColor: Colors.white.toARGB32(),
          textSize: 12,
          textAllowOverlap: true,
        ),
      );
    }
    if (!await map.style.styleLayerExists('cargo-vehicle-symbols')) {
      await map.style.addLayer(
        SymbolLayer(
          id: 'cargo-vehicle-symbols',
          sourceId: 'cargo-vehicles',
          filter: <Object>[
            '!',
            <Object>['has', 'point_count'],
          ],
          iconImageExpression: <Object>['get', 'marker'],
          iconSizeExpression: <Object>[
            'interpolate',
            <Object>['linear'],
            <Object>['zoom'],
            10,
            0.28,
            13,
            0.42,
            16,
            0.50,
          ],
          iconAllowOverlap: false,
          iconIgnorePlacement: false,
          iconPadding: 4,
        ),
      );
    }
    await _installInteractions(map);
    if (generation == _mapGeneration) {
      await _sourceBuffer.attach(_writeVehicleSource);
    }
  }

  Future<void> _installMarkerImages(MapboxMap map) async {
    for (final color in <String, Color>{
      'white': const Color(0xFFF4F5F5),
      'grey': const Color(0xFF9EA6AA),
      'black': const Color(0xFF222B30),
    }.entries) {
      for (final body in VehicleMarkerBodyStyle.values) {
        for (final selected in [false, true]) {
          final id = '${color.key}-${body.name}${selected ? '-selected' : ''}';
          final bytes = await VehicleMarkerRenderer.render(
            vehicleColor: color.value,
            bodyStyle: body,
            selected: selected,
          );
          await map.style.addStyleImage(
            id,
            2,
            MbxImage(width: 208, height: 136, data: bytes),
            false,
            const [],
            const [],
            null,
          );
        }
      }
    }
  }

  Future<void> _installInteractions(MapboxMap map) async {
    if (_interactionsInstalled) return;

    final vehicleTap = TapInteraction(
      FeaturesetDescriptor(layerId: 'cargo-vehicle-symbols'),
      (feature, _) {
        final propertyId = feature.properties['vehicleId'];
        final id = propertyId is String ? propertyId : feature.id?.id;
        if (id == null) return;
        final vehicles = _vehiclesForActiveArea(
          ref.read(mapVehiclesProvider).asData?.value ?? const <Vehicle>[],
        );
        final match = vehicles.where((vehicle) => vehicle.id == id).firstOrNull;
        if (match != null) {
          unawaited(_selectVehicle(match, showSheet: true));
        }
      },
      radius: 18,
      stopPropagation: true,
    );
    map.addInteraction(vehicleTap, interactionID: 'cargo-vehicle-tap');

    final clusterTap = TapInteraction(
      FeaturesetDescriptor(layerId: 'cargo-vehicle-clusters'),
      (_, gesture) {
        unawaited(
          map.flyTo(
            CameraOptions(center: gesture.point, zoom: 12.2),
            MapAnimationOptions(duration: 550, startDelay: 0),
          ),
        );
      },
      radius: 18,
      stopPropagation: true,
    );
    map.addInteraction(clusterTap, interactionID: 'cargo-cluster-tap');
    _interactionsInstalled = true;
  }

  Future<void> _writeVehicleSource(List<Vehicle> vehicles) async {
    final source = _vehicleSource;
    if (!_styleReady || source == null) return;
    await source.updateGeoJSON(_vehicleGeoJson(vehicles));
  }

  List<Vehicle> _vehiclesForActiveArea(List<Vehicle> vehicles) {
    return vehiclesInsideBounds(vehicles, _activeSearchBounds);
  }

  Future<void> _searchCurrentArea() async {
    HapticFeedback.selectionClick();
    final map = _map;
    if (map == null || !_styleReady) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Harita hazır olduğunda bu bölgede arayabilirsiniz.'),
          ),
        );
      }
      return;
    }

    try {
      final camera = await map.getCameraState();
      final bounds = await map.coordinateBoundsForCamera(
        CameraOptions(
          center: camera.center,
          padding: camera.padding,
          zoom: camera.zoom,
          bearing: camera.bearing,
          pitch: camera.pitch,
        ),
      );
      if (!mounted || map != _map) return;

      final searchBounds = MapSearchBounds(
        south: bounds.southwest.coordinates.lat.toDouble(),
        west: bounds.southwest.coordinates.lng.toDouble(),
        north: bounds.northeast.coordinates.lat.toDouble(),
        east: bounds.northeast.coordinates.lng.toDouble(),
      );
      final allVehicles =
          ref.read(mapVehiclesProvider).asData?.value ?? const <Vehicle>[];
      final visibleVehicles = vehiclesInsideBounds(allVehicles, searchBounds);
      setState(() {
        _activeSearchBounds = searchBounds;
        _showSearchArea = false;
      });
      _sourceBuffer.stage(visibleVehicles);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bu bölge aranamadı. Lütfen yeniden deneyin.'),
        ),
      );
    }
  }

  String _vehicleGeoJson(List<Vehicle> vehicles) {
    return jsonEncode(<String, Object>{
      'type': 'FeatureCollection',
      'features': vehicles.map((vehicle) {
        return <String, Object>{
          'type': 'Feature',
          'id': vehicle.id,
          'properties': <String, Object>{
            'vehicleId': vehicle.id,
            'marker': _markerKey(vehicle),
            'model': vehicle.displayName,
          },
          'geometry': <String, Object>{
            'type': 'Point',
            'coordinates': <double>[vehicle.longitude, vehicle.latitude],
          },
        };
      }).toList(),
    });
  }

  String _markerKey(Vehicle vehicle) {
    final color = switch (vehicle.color.toLowerCase()) {
      final text when text.contains('siyah') => 'black',
      final text when text.contains('gri') => 'grey',
      _ => 'white',
    };
    final body = switch (vehicle.segment) {
      VehicleSegment.suv => VehicleMarkerBodyStyle.suv,
      _
          when const [
            'Egea',
            'Megane Sedan',
            'Corolla',
            'Focus',
          ].contains(vehicle.model) =>
        VehicleMarkerBodyStyle.sedan,
      _ => VehicleMarkerBodyStyle.hatchback,
    };
    return '$color-${body.name}';
  }

  Future<void> _selectVehicle(
    Vehicle vehicle, {
    required bool showSheet,
  }) async {
    if (showSheet && _previewOpening) return;
    HapticFeedback.selectionClick();
    if (mounted) {
      setState(() => _selectedVehicleId = vehicle.id);
    }
    unawaited(_applyVehicleSelection(vehicle.id));

    if (!showSheet || !mounted) return;
    _previewOpening = true;
    try {
      await VehiclePreviewSheet.show(context, vehicle: vehicle);
    } finally {
      _previewOpening = false;
      if (mounted && _selectedVehicleId == vehicle.id) {
        setState(() => _selectedVehicleId = null);
        unawaited(_applyVehicleSelection(null));
      }
    }
  }

  Future<void> _applyVehicleSelection(String? vehicleId) async {
    final map = _map;
    if (map != null && _styleReady) {
      try {
        await map.style.setStyleLayerProperty(
          'cargo-vehicle-symbols',
          'icon-image',
          <Object>[
            'case',
            <Object>[
              '==',
              <Object>['get', 'vehicleId'],
              vehicleId ?? '',
            ],
            <Object>[
              'concat',
              <Object>['get', 'marker'],
              '-selected',
            ],
            <Object>['get', 'marker'],
          ],
        );
        if (map != _map || !_styleReady) return;
        await map.style.setStyleLayerProperty(
          'cargo-vehicle-symbols',
          'icon-size',
          <Object>[
            'case',
            <Object>[
              '==',
              <Object>['get', 'vehicleId'],
              vehicleId ?? '',
            ],
            0.50,
            <Object>[
              'interpolate',
              <Object>['linear'],
              <Object>['zoom'],
              10,
              0.28,
              13,
              0.42,
              16,
              0.50,
            ],
          ],
        );
      } catch (error, stackTrace) {
        if (kDebugMode) {
          debugPrint('Vehicle marker selection could not be styled: $error');
          debugPrintStack(stackTrace: stackTrace);
        }
      }
    }
  }

  void _retryMap() {
    HapticFeedback.selectionClick();
    _sourceBuffer.detach();
    final allVehicles =
        ref.read(mapVehiclesProvider).asData?.value ?? const <Vehicle>[];
    _sourceBuffer.stage(allVehicles);
    setState(() {
      _mapGeneration += 1;
      _map = null;
      _vehicleSource = null;
      _styleReady = false;
      _mapLoaded = false;
      _interactionsInstalled = false;
      _mapError = null;
      _showSearchArea = false;
      _activeSearchBounds = null;
      _selectedVehicleId = null;
      _viewport = _vanViewport;
    });
  }

  Future<void> _locateUser() async {
    HapticFeedback.selectionClick();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Demo sürümünde canlı konum izni bağlı değil. '
          'Güvenli Van demo konumu gösteriliyor.',
        ),
        duration: Duration(seconds: 3),
      ),
    );
    await _recenterMap(haptic: false);
  }

  Future<void> _recenter() async {
    await _recenterMap();
  }

  Future<void> _recenterMap({bool haptic = true}) async {
    if (haptic) HapticFeedback.selectionClick();
    final allVehicles =
        ref.read(mapVehiclesProvider).asData?.value ?? const <Vehicle>[];
    setState(() {
      _viewport = const IdleViewportState();
      _activeSearchBounds = null;
      _showSearchArea = false;
    });
    _sourceBuffer.stage(allVehicles);
    await _map?.flyTo(
      CameraOptions(center: _vanCenter, zoom: 12.35, pitch: 16),
      MapAnimationOptions(duration: 600, startDelay: 0),
    );
  }
}

class _MapHeader extends StatelessWidget {
  const _MapHeader({required this.onProfileTap});

  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: MediaQuery.paddingOf(context).top + 12,
      left: 16,
      right: 16,
      child: Row(
        children: [
          Container(
            height: 54,
            padding: const EdgeInsets.fromLTRB(4, 5, 14, 5),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 18,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const BrandLogo.compact(width: 72, height: 38),
                Container(width: 1, height: 24, color: AppColors.border),
                const SizedBox(width: 10),
                const Icon(
                  Icons.location_on_rounded,
                  color: AppColors.accent,
                  size: 19,
                ),
                const SizedBox(width: 4),
                const Text(
                  'Van',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          const Spacer(),
          _HeaderIcon(
            icon: Icons.notifications_none_rounded,
            onTap: () {
              HapticFeedback.selectionClick();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Yeni bildiriminiz bulunmuyor.'),
                  duration: Duration(seconds: 2),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Profil',
            child: InkWell(
              onTap: onProfileTap,
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: const [
                    BoxShadow(color: AppColors.shadow, blurRadius: 16),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CA',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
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

class _HeaderIcon extends StatelessWidget {
  const _HeaderIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.96),
      borderRadius: BorderRadius.circular(16),
      elevation: 2,
      shadowColor: AppColors.shadow,
      child: IconButton(
        tooltip: 'Bildirimler',
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }
}

class _MapControls extends StatelessWidget {
  const _MapControls({
    required this.onLocate,
    required this.onRecenter,
    required this.onFilter,
  });

  final VoidCallback onLocate;
  final VoidCallback onRecenter;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _MapControl(
          icon: Icons.my_location_rounded,
          label: 'Konumum',
          onTap: onLocate,
        ),
        const SizedBox(height: 8),
        _MapControl(
          icon: Icons.center_focus_strong_rounded,
          label: 'Yeniden ortala',
          onTap: onRecenter,
        ),
        const SizedBox(height: 8),
        _MapControl(icon: Icons.tune_rounded, label: 'Filtre', onTap: onFilter),
      ],
    );
  }
}

class _MapControl extends StatelessWidget {
  const _MapControl({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
      elevation: 3,
      shadowColor: AppColors.shadow,
      child: IconButton(
        tooltip: label,
        onPressed: onTap,
        icon: Icon(icon, size: 21),
      ),
    );
  }
}

class _NearbyVehiclesSheet extends StatelessWidget {
  const _NearbyVehiclesSheet({
    required this.vehicles,
    required this.onVehicleTap,
    required this.onEmptyAction,
  });

  final List<Vehicle> vehicles;
  final ValueChanged<Vehicle> onVehicleTap;
  final VoidCallback onEmptyAction;

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.20,
      minChildSize: 0.16,
      maxChildSize: 0.56,
      snap: true,
      snapSizes: const [0.20, 0.56],
      builder: (context, controller) {
        return Material(
          color: AppColors.surface,
          elevation: 16,
          shadowColor: Colors.black26,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          clipBehavior: Clip.antiAlias,
          child: CustomScrollView(
            controller: controller,
            slivers: [
              SliverToBoxAdapter(
                child: Column(
                  children: [
                    const SizedBox(height: 9),
                    Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.border,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 13, 20, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Yakınındaki Araçlar',
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${vehicles.length} araç müsait',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.accentLight,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.circle,
                                  size: 8,
                                  color: AppColors.accent,
                                ),
                                SizedBox(width: 6),
                                Text(
                                  'Canlı',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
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
              ),
              if (vehicles.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: AppEmptyState(
                    title: 'Bu bölgede araç yok',
                    message:
                        'Haritayı Van merkeze alarak yakındaki araçları yeniden gösterin.',
                    actionLabel: 'Yakındaki Araçları Göster',
                    onAction: onEmptyAction,
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                  sliver: SliverList.separated(
                    itemCount: vehicles.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(height: 9),
                    itemBuilder: (context, index) {
                      final vehicle = vehicles[index];
                      return _NearbyVehicleRow(
                        vehicle: vehicle,
                        onTap: () => onVehicleTap(vehicle),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _NearbyVehicleRow extends StatelessWidget {
  const _NearbyVehicleRow({required this.vehicle, required this.onTap});

  final Vehicle vehicle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      key: ValueKey('vehicle-row-${vehicle.id}'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                vehicle.imageGallery.front,
                width: 82,
                height: 56,
                fit: BoxFit.cover,
                cacheWidth: 246,
                errorBuilder: (context, error, stackTrace) => const SizedBox(
                  width: 82,
                  height: 56,
                  child: ColoredBox(
                    color: AppColors.surfaceMuted,
                    child: Icon(Icons.directions_car_rounded),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    vehicle.displayName,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${vehicle.transmission.label} • ${_distanceLabel(vehicle.distanceMeters)}',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '₺${vehicle.hourlyPrice}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const Text(
              ' /sa',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 10),
            ),
          ],
        ),
      ),
    );
  }
}

class VehiclePreviewSheet extends ConsumerStatefulWidget {
  const VehiclePreviewSheet({required this.vehicle, super.key});

  final Vehicle vehicle;

  static Future<void> show(BuildContext context, {required Vehicle vehicle}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VehiclePreviewSheet(vehicle: vehicle),
    );
  }

  @override
  ConsumerState<VehiclePreviewSheet> createState() =>
      _VehiclePreviewSheetState();
}

class _VehiclePreviewSheetState extends ConsumerState<VehiclePreviewSheet> {
  bool _favorite = false;

  @override
  Widget build(BuildContext context) {
    final vehicle = widget.vehicle;
    final providerAsync = ref.watch(
      vehicleProviderCompanyProvider(vehicle.providerId),
    );
    final pricingAsync = ref.watch(pricingPackagesProvider(vehicle.id));
    return Material(
      key: ValueKey('vehicle-preview-${vehicle.id}'),
      color: AppColors.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          10,
          20,
          MediaQuery.paddingOf(context).bottom + 18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 16 / 8.5,
                child: Image.asset(
                  vehicle.imageGallery.front,
                  fit: BoxFit.cover,
                  cacheWidth: 1000,
                  frameBuilder: (context, child, frame, _) => AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 250),
                    child: child,
                  ),
                  errorBuilder: (context, error, stackTrace) =>
                      const ColoredBox(
                        color: AppColors.surfaceMuted,
                        child: Center(
                          child: Icon(Icons.directions_car_rounded, size: 54),
                        ),
                      ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vehicle.displayNameWithTrim,
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${vehicle.year} • ${vehicle.color} • ${vehicle.segment.label}',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₺${vehicle.hourlyPrice}',
                      style: const TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      '/ saat',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 13),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FeaturePill(
                  icon: Icons.star_rounded,
                  label: '${vehicle.rating}',
                ),
                _FeaturePill(
                  icon: Icons.near_me_outlined,
                  label: _distanceLabel(vehicle.distanceMeters),
                ),
                _FeaturePill(
                  icon: Icons.directions_walk_rounded,
                  label: _walkingLabel(vehicle.distanceMeters),
                ),
                _FeaturePill(
                  icon: Icons.check_circle_outline_rounded,
                  label: vehicle.status.label,
                ),
              ],
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FeaturePill(
                  icon: Icons.sync_alt_rounded,
                  label: vehicle.transmission.label,
                ),
                _FeaturePill(
                  icon: Icons.local_gas_station_outlined,
                  label: vehicle.fuelType.label,
                ),
                _FeaturePill(
                  icon: Icons.water_drop_outlined,
                  label: 'Yakıt %${vehicle.fuelLevel}',
                ),
                _FeaturePill(
                  icon: Icons.route_outlined,
                  label: '${vehicle.estimatedRange} km menzil',
                ),
                _FeaturePill(
                  icon: Icons.airline_seat_recline_normal_rounded,
                  label: '${vehicle.seatCount} koltuk',
                ),
                const _FeaturePill(icon: Icons.ac_unit_rounded, label: 'Klima'),
              ],
            ),
            const SizedBox(height: 20),
            const Text(
              'Araç Sağlayıcısı',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            providerAsync.when(
              data: (provider) {
                if (provider == null) {
                  return const _ProviderPreview(name: 'Sağlayıcı bilgisi yok');
                }
                return _ProviderPreview(
                  name: provider.name,
                  rating: provider.rating,
                  reviewCount: provider.reviewCount,
                );
              },
              loading: () => const AppSkeleton(height: 66),
              error: (_, _) =>
                  const _ProviderPreview(name: 'Sağlayıcı bilgisi alınamadı'),
            ),
            const SizedBox(height: 20),
            const Text(
              'Fiyat Seçenekleri',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            pricingAsync.when(
              data: (packages) => LayoutBuilder(
                builder: (context, constraints) {
                  final tileWidth = (constraints.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: packages
                        .map(
                          (item) => SizedBox(
                            width: tileWidth,
                            child: _PreviewPriceTile(item: item),
                          ),
                        )
                        .toList(growable: false),
                  );
                },
              ),
              loading: () => const AppSkeleton(height: 136),
              error: (_, _) => const _PreviewDataError(
                message: 'Fiyat seçenekleri şu anda alınamıyor.',
              ),
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: AppButton.primary(
                    label: 'Aracı İncele',
                    trailingIcon: Icons.arrow_forward_rounded,
                    onPressed: () {
                      Navigator.pop(context);
                      context.push('/vehicle/${vehicle.id}');
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppButton.secondary(
                    label: _favorite ? 'Favoride' : 'Favori',
                    leadingIcon: _favorite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    onPressed: () async {
                      final value = await ref
                          .read(vehicleRepositoryProvider)
                          .toggleFavorite(vehicle.id);
                      if (mounted) setState(() => _favorite = value);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderPreview extends StatelessWidget {
  const _ProviderPreview({required this.name, this.rating, this.reviewCount});

  final String name;
  final double? rating;
  final int? reviewCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('vehicle-preview-provider'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.storefront_outlined, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          if (rating != null) ...[
            const Icon(Icons.star_rounded, size: 17, color: AppColors.warning),
            const SizedBox(width: 3),
            Text(
              "$rating${reviewCount == null ? '' : ' • $reviewCount'}",
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

class _PreviewPriceTile extends StatelessWidget {
  const _PreviewPriceTile({required this.item});

  final PricingPackage item;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: ValueKey('preview-price-${item.duration.name}'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.title, style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 3),
          Text(
            '₺${item.price}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          const Text(
            'Demo fiyatı',
            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _PreviewDataError extends StatelessWidget {
  const _PreviewDataError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, size: 19),
          const SizedBox(width: 8),
          Expanded(child: Text(message)),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.primary),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MapLoadingState extends StatelessWidget {
  const _MapLoadingState();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF0F3F4),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const AppLoadingIndicator(label: 'Van haritası hazırlanıyor'),
        ),
      ),
    );
  }
}

class _MapConfigurationState extends StatelessWidget {
  const _MapConfigurationState({
    this.title = 'Canlı Van haritası hazır',
    this.message =
        'Mapbox görünümünü açmak için uygulamayı MAPBOX_ACCESS_TOKEN ile başlatın. Araç listesini aşağıdan keşfedebilirsiniz.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE8EEF0), Color(0xFFDCE5E7)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(32, 40, 32, 160),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.border),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.shadow,
                  blurRadius: 20,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.map_outlined,
                  size: 38,
                  color: AppColors.primary,
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    height: 1.45,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NearbyVehiclesSkeleton extends StatelessWidget {
  const _NearbyVehiclesSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        child: SizedBox(
          height: 156,
          width: double.infinity,
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppSkeleton(width: 180, height: 20),
                SizedBox(height: 10),
                AppSkeleton(width: 96, height: 13),
                SizedBox(height: 18),
                AppSkeleton(height: 50),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NearbyVehiclesError extends StatelessWidget {
  const _NearbyVehiclesError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        child: SizedBox(
          height: 190,
          child: AppErrorState(
            title: 'Araçlar yüklenemedi',
            message: 'Bağlantınızı kontrol edip yeniden deneyin.',
            onRetry: onRetry,
          ),
        ),
      ),
    );
  }
}

String _distanceLabel(int? meters) {
  if (meters == null) return 'Yakınında';
  if (meters < 1000) return '$meters m';
  return '${(meters / 1000).toStringAsFixed(1)} km';
}

String _walkingLabel(int? meters) {
  if (meters == null) return 'Yürüme süresi hesaplanıyor';
  final estimatedMinutes = (meters / 75).ceil();
  final minutes = estimatedMinutes < 1 ? 1 : estimatedMinutes;
  return '$minutes dk yürüme';
}
