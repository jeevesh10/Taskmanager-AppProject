// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:appmaking/main.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets('App loads task manager home screen', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TaskApp());
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Task Manager'), findsOneWidget);
    expect(find.text('New Task'), findsOneWidget);
  });
}
