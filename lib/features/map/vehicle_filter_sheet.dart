import 'package:cargo_mobile/core/constants/app_colors.dart';
import 'package:cargo_mobile/data/data.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class VehicleFilterSheet extends StatefulWidget {
  const VehicleFilterSheet({required this.initialFilter, super.key});

  final VehicleFilter initialFilter;

  static Future<VehicleFilter?> show(
    BuildContext context, {
    required VehicleFilter initialFilter,
  }) {
    return showModalBottomSheet<VehicleFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VehicleFilterSheet(initialFilter: initialFilter),
    );
  }

  @override
  State<VehicleFilterSheet> createState() => _VehicleFilterSheetState();
}

class _VehicleFilterSheetState extends State<VehicleFilterSheet> {
  static const double _minimumPrice = 100;
  static const double _maximumPrice = 700;

  late final Set<String> _selected;
  late RangeValues _price;

  @override
  void initState() {
    super.initState();
    final filter = widget.initialFilter;
    _selected = <String>{
      ...filter.transmissions.map((value) => value.label),
      ...filter.segments.map((value) => value.label),
      ...filter.fuelTypes.map((value) => value.label),
      ...filter.requiredFeatures.map((value) => value.label),
    };
    _price = RangeValues(
      (filter.minimumHourlyPrice ?? _minimumPrice)
          .clamp(_minimumPrice, _maximumPrice)
          .toDouble(),
      (filter.maximumHourlyPrice ?? _maximumPrice)
          .clamp(_minimumPrice, _maximumPrice)
          .toDouble(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.83,
      minChildSize: 0.55,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, controller) {
        return Material(
          color: AppColors.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD7DEE2),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 12, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Araçları Filtrele',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _selected.clear();
                        _price = const RangeValues(
                          _minimumPrice,
                          _maximumPrice,
                        );
                      }),
                      child: const Text('Temizle'),
                    ),
                    IconButton(
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 120),
                  children: [
                    _FilterGroup(
                      title: 'Şanzıman',
                      values: const ['Otomatik', 'Manuel'],
                      selected: _selected,
                      onChanged: _toggle,
                    ),
                    _FilterGroup(
                      title: 'Segment',
                      values: const ['Ekonomi', 'Comfort', 'SUV'],
                      selected: _selected,
                      onChanged: _toggle,
                    ),
                    _FilterGroup(
                      title: 'Yakıt',
                      values: const ['Benzin', 'Dizel', 'Hibrit', 'Elektrik'],
                      selected: _selected,
                      onChanged: _toggle,
                    ),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        Text(
                          'Saatlik Fiyat',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const Spacer(),
                        Text(
                          '₺${_price.start.round()} – ₺${_price.end.round()}',
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    RangeSlider(
                      values: _price,
                      min: _minimumPrice,
                      max: _maximumPrice,
                      divisions: 24,
                      onChanged: (value) => setState(() => _price = value),
                    ),
                    const SizedBox(height: 18),
                    _FilterGroup(
                      title: 'Araç Özelliği',
                      values: const ['CarPlay', 'Android Auto', 'Bluetooth'],
                      selected: _selected,
                      onChanged: _toggle,
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  22,
                  14,
                  22,
                  MediaQuery.paddingOf(context).bottom + 14,
                ),
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: Color(0xFFE7ECEF))),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      Navigator.pop(context, _buildFilter());
                    },
                    child: const Text('Araçları Göster'),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _toggle(String value) {
    setState(() {
      if (_selected.contains(value)) {
        _selected.remove(value);
      } else {
        _selected.add(value);
      }
    });
  }

  VehicleFilter _buildFilter() {
    return VehicleFilter(
      transmissions: Transmission.values
          .where((value) => _selected.contains(value.label))
          .toSet(),
      segments: VehicleSegment.values
          .where((value) => _selected.contains(value.label))
          .toSet(),
      fuelTypes: FuelType.values
          .where((value) => _selected.contains(value.label))
          .toSet(),
      requiredFeatures: const <VehicleFeature>[
        VehicleFeature.carPlay,
        VehicleFeature.androidAuto,
        VehicleFeature.bluetooth,
      ].where((value) => _selected.contains(value.label)).toSet(),
      minimumHourlyPrice: _price.start.round(),
      maximumHourlyPrice: _price.end.round(),
    );
  }
}

class _FilterGroup extends StatelessWidget {
  const _FilterGroup({
    required this.title,
    required this.values,
    required this.selected,
    required this.onChanged,
  });

  final String title;
  final List<String> values;
  final Set<String> selected;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: values.map((value) {
              final active = selected.contains(value);
              return FilterChip(
                selected: active,
                showCheckmark: false,
                avatar: active
                    ? const Icon(Icons.check_rounded, size: 16)
                    : null,
                label: Text(value),
                onSelected: (_) => onChanged(value),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
