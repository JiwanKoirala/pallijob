import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pallijob/widgets/pallijob_brand.dart';

void main() {
  testWidgets('brand artwork is semantic and uses the declared assets', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(children: [PalliJobBrandMark(), PalliJobWordmark()]),
        ),
      ),
    );

    expect(find.bySemanticsLabel('PalliJob'), findsNWidgets(2));
    expect(find.byType(Image), findsNWidgets(2));
  });
}
