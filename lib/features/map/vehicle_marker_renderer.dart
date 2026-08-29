import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

enum VehicleMarkerBodyStyle { hatchback, sedan, suv }

/// Renders and caches compact, model-shaped vehicle markers for Mapbox.
/// The UI never uses generic map pins; body profile and paint color convey the
/// vehicle directly at a glance.
class VehicleMarkerRenderer {
  VehicleMarkerRenderer._();

  static final Map<String, Uint8List> _cache = {};

  static Future<Uint8List> render({
    required Color vehicleColor,
    required VehicleMarkerBodyStyle bodyStyle,
    bool selected = false,
  }) async {
    final key = '${vehicleColor.toARGB32()}-${bodyStyle.name}-$selected';
    final cached = _cache[key];
    if (cached != null) return cached;

    const logicalWidth = 104.0;
    const logicalHeight = 68.0;
    const pixelRatio = 2.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(pixelRatio);

    final plateRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(4, 4, 96, 58),
      const Radius.circular(22),
    );
    canvas.drawShadow(
      Path()..addRRect(plateRect),
      const Color(0x55081920),
      selected ? 8 : 5,
      true,
    );
    canvas.drawRRect(
      plateRect,
      Paint()..color = selected ? const Color(0xFFDDF7ED) : Colors.white,
    );
    canvas.drawRRect(
      plateRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3 : 1.2
        ..color = selected ? const Color(0xFF18B981) : const Color(0x1F0B1F2A),
    );

    final car = _carPath(bodyStyle);
    canvas.drawShadow(car, const Color(0x45000000), 2.5, true);
    canvas.drawPath(car, Paint()..color = vehicleColor);
    canvas.drawPath(
      car,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round
        ..color = const Color(0xFF172933),
    );

    final windows = _windowPath(bodyStyle);
    canvas.drawPath(windows, Paint()..color = const Color(0xFF29424E));

    for (final center in const [Offset(31, 50), Offset(76, 50)]) {
      canvas.drawCircle(center, 8.2, Paint()..color = const Color(0xFF13232E));
      canvas.drawCircle(center, 3.5, Paint()..color = const Color(0xFF9AA7AD));
    }

    if (selected) {
      canvas.drawCircle(
        const Offset(92, 14),
        6,
        Paint()..color = const Color(0xFF18B981),
      );
      canvas.drawCircle(const Offset(92, 14), 3, Paint()..color = Colors.white);
    }

    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (logicalWidth * pixelRatio).round(),
      (logicalHeight * pixelRatio).round(),
    );
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    final bytes = byteData!.buffer.asUint8List();
    _cache[key] = bytes;
    return bytes;
  }

  static Path _carPath(VehicleMarkerBodyStyle style) {
    final path = Path()..moveTo(14, 45);
    switch (style) {
      case VehicleMarkerBodyStyle.hatchback:
        path
          ..lineTo(18, 35)
          ..quadraticBezierTo(20, 30, 29, 28)
          ..lineTo(39, 18)
          ..quadraticBezierTo(42, 15, 49, 15)
          ..lineTo(64, 15)
          ..quadraticBezierTo(68, 16, 72, 21)
          ..lineTo(82, 32)
          ..quadraticBezierTo(91, 34, 94, 41)
          ..lineTo(94, 48)
          ..lineTo(87, 50)
          ..quadraticBezierTo(84, 39, 76, 39)
          ..quadraticBezierTo(67, 39, 66, 50)
          ..lineTo(42, 50)
          ..quadraticBezierTo(40, 39, 31, 39)
          ..quadraticBezierTo(22, 39, 21, 50)
          ..lineTo(14, 48)
          ..close();
      case VehicleMarkerBodyStyle.sedan:
        path
          ..lineTo(19, 35)
          ..lineTo(35, 31)
          ..lineTo(45, 19)
          ..quadraticBezierTo(48, 16, 54, 16)
          ..lineTo(68, 16)
          ..lineTo(79, 31)
          ..lineTo(92, 35)
          ..quadraticBezierTo(96, 37, 96, 43)
          ..lineTo(96, 48)
          ..lineTo(87, 50)
          ..quadraticBezierTo(84, 39, 76, 39)
          ..quadraticBezierTo(67, 39, 66, 50)
          ..lineTo(42, 50)
          ..quadraticBezierTo(40, 39, 31, 39)
          ..quadraticBezierTo(22, 39, 21, 50)
          ..lineTo(14, 48)
          ..close();
      case VehicleMarkerBodyStyle.suv:
        path
          ..lineTo(18, 29)
          ..lineTo(37, 26)
          ..lineTo(45, 16)
          ..lineTo(70, 16)
          ..lineTo(80, 27)
          ..lineTo(91, 30)
          ..quadraticBezierTo(96, 33, 96, 42)
          ..lineTo(96, 48)
          ..lineTo(88, 50)
          ..quadraticBezierTo(85, 38, 76, 38)
          ..quadraticBezierTo(66, 38, 65, 50)
          ..lineTo(43, 50)
          ..quadraticBezierTo(40, 38, 31, 38)
          ..quadraticBezierTo(21, 38, 20, 50)
          ..lineTo(14, 48)
          ..close();
    }
    return path;
  }

  static Path _windowPath(VehicleMarkerBodyStyle style) {
    switch (style) {
      case VehicleMarkerBodyStyle.hatchback:
        return Path()
          ..moveTo(41, 20)
          ..lineTo(49, 18)
          ..lineTo(63, 18)
          ..lineTo(75, 31)
          ..lineTo(34, 31)
          ..close();
      case VehicleMarkerBodyStyle.sedan:
        return Path()
          ..moveTo(47, 20)
          ..lineTo(55, 19)
          ..lineTo(66, 19)
          ..lineTo(75, 31)
          ..lineTo(38, 31)
          ..close();
      case VehicleMarkerBodyStyle.suv:
        return Path()
          ..moveTo(47, 19)
          ..lineTo(68, 19)
          ..lineTo(76, 27)
          ..lineTo(39, 27)
          ..close();
    }
  }
}
