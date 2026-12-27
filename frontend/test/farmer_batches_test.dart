import 'package:bambootrace/screens/farmer/farmer_batches_tab.dart';
import 'package:bambootrace/widgets/image_picker_field.dart';
import 'package:bambootrace/widgets/remote_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final width in [320.0, 1280.0]) {
    testWidgets('visible action and compact images at width $width', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(Size(width, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var loads = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FarmerBatchesTab(
              loadBatches: () async {
                loads++;
                if (loads == 1) return [];
                return List.generate(
                  12,
                  (i) => {
                    'batchId': 'FARM-2026-$i',
                    'type': 'Balcooa Bamboo',
                    'quantityAvailable': 12,
                    'price': 25.5,
                    'location': 'Mysuru',
                  },
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final add = find.text('Add Batch');
      expect(add.hitTestable(), findsOneWidget);
      await tester.tap(add);
      await tester.pumpAndSettle();
      expect(find.text('Batch ID'), findsNothing);
      expect(find.text('Price per kg (₹)'), findsOneWidget);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '12');
      await tester.enterText(fields.at(2), '25.50');
      await tester.pumpAndSettle();
      expect(find.text('Batch total: ₹306.00'), findsOneWidget);
      await tester.enterText(fields.at(1), 'bundle');
      await tester.pumpAndSettle();
      expect(find.text('Price per bundle (₹)'), findsOneWidget);
      await tester.enterText(fields.at(2), '');
      await tester.pumpAndSettle();
      expect(find.textContaining('Batch total:'), findsNothing);
      final preview = find.descendant(
        of: find.byType(ImagePickerField),
        matching: find.byType(AspectRatio),
      );
      expect(tester.getSize(preview).height, lessThanOrEqualTo(120));
      Navigator.of(tester.element(preview)).pop(true);
      await tester.pumpAndSettle();
      expect(loads, 2);
      expect(find.textContaining('FARM-2026-0'), findsOneWidget);
      expect(find.text('₹25.50 per kg'), findsWidgets);
      expect(
        tester.getSize(find.byType(RemoteImage).first).width,
        lessThanOrEqualTo(96),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(add.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
