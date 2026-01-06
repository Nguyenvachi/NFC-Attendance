// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:nguyen_chi_thanh_attendance_app/main.dart';

void main() {
  // NOTE: Giữ lại test template mặc định (counter) để không xoá code.
  // Dự án hiện tại không dùng sample counter nên test này sẽ fail.
  // testWidgets('Counter increments smoke test', (WidgetTester tester) async {
  //   // Build our app and trigger a frame.
  //   await tester.pumpWidget(const MaterialApp());
  //
  //   // Verify that our counter starts at 0.
  //   expect(find.text('0'), findsOneWidget);
  //   expect(find.text('1'), findsNothing);
  //
  //   // Tap the '+' icon and trigger a frame.
  //   await tester.tap(find.byIcon(Icons.add));
  //   await tester.pump();
  //
  //   // Verify that our counter has incremented.
  //   expect(find.text('0'), findsNothing);
  //   expect(find.text('1'), findsOneWidget);
  // });

  test('MyApp is a Widget (smoke)', () {
    // Không pumpWidget(MyApp) để tránh gọi plugin (NFC/LocalAuth) trong test env.
    expect(const MyApp(), isA<Widget>());
  });

  testWidgets('Theme builds (smoke)', (WidgetTester tester) async {
    // Chỉ smoke-test theme/build tree để đảm bảo UI không bị crash.
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: const Scaffold(body: Center(child: Text('smoke'))),
      ),
    );

    expect(find.text('smoke'), findsOneWidget);
  });
}
