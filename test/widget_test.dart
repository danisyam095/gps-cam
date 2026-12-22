import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gps_cam/theme.dart';

void main() {
  testWidgets('GPS Cam design theme renders', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: GpsCamTheme.dark,
        home: const Scaffold(
          body: Center(child: Text('GPS Cam')),
        ),
      ),
    );

    expect(find.text('GPS Cam'), findsOneWidget);
  });
}
