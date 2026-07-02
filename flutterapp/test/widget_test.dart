import 'package:flutter_test/flutter_test.dart';

import 'package:flutter/material.dart';
import 'package:newsmartkitchen/widgets/kit.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() {
  testWidgets('EmptyState renders title and subtitle', (WidgetTester tester) async {
    await tester.pumpWidget(
      ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, child) => const MaterialApp(
          home: Scaffold(
            body: EmptyState(
              icon: Icons.error,
              title: 'No Data',
              subtitle: 'Please try again',
            ),
          ),
        ),
      ),
    );

    expect(find.text('No Data'), findsOneWidget);
    expect(find.text('Please try again'), findsOneWidget);
    expect(find.byIcon(Icons.error), findsOneWidget);
  });
}
