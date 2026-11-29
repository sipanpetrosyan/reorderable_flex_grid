import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';

Future<TestGesture> _lift(WidgetTester tester) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text('A')));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  await gesture.moveBy(const Offset(50, 50));
  await tester.pump();
  return gesture;
}

void main() {
  testWidgets('drag proxy keeps the text style around the grid', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: DefaultTextStyle(
          style: const TextStyle(fontSize: 31),
          child: ReorderableFlexGrid(
            onReorder: (_, __) {},
            children: [
              for (final label in ['A', 'B'])
                ReorderableGridItem(key: ValueKey(label), child: Text(label)),
            ],
          ),
        ),
      ),
    );

    final gesture = await _lift(tester);
    expect(find.text('A'), findsNWidgets(2));
    final proxy = tester.element(find.text('A').last);
    expect(DefaultTextStyle.of(proxy).style.fontSize, 31);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('InkWell tiles can be dragged with a Material proxyDecorator', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReorderableFlexGrid(
            onReorder: (_, __) {},
            proxyDecorator: (child, index, animation) =>
                Material(type: MaterialType.transparency, child: child),
            children: [
              for (final label in ['A', 'B'])
                ReorderableGridItem(
                  key: ValueKey(label),
                  child: InkWell(onTap: () {}, child: Text(label)),
                ),
            ],
          ),
        ),
      ),
    );

    final gesture = await _lift(tester);
    expect(tester.takeException(), isNull);

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
