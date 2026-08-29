import 'package:cargo_mobile/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app launches into branded splash', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: CargoApp()));
    await tester.pump();

    expect(find.bySemanticsLabel('CarGo'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
