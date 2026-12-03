import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';

const _labels = ['A', 'B', 'C', 'D', 'E', 'F'];

/// Holds the item order and applies reorders, like a typical parent would.
///
/// The default test surface is 800x600, so with no app bar every tile is a
/// 400x400 square and the tiles form rows of two.
class _Harness extends StatefulWidget {
  const _Harness({
    this.applyReorder = true,
    this.enabled = true,
    this.appBar,
    this.width,
    this.notDraggable = const {},
    this.onReorder,
    this.onReorderStart,
    this.onReorderEnd,
    this.controller,
  });

  final bool applyReorder;
  final bool enabled;
  final PreferredSizeWidget? appBar;
  final double? width;
  final Set<String> notDraggable;
  final ReorderableFlexGridCallback? onReorder;
  final ValueChanged<int>? onReorderStart;
  final ValueChanged<int>? onReorderEnd;
  final ScrollController? controller;

  @override
  State<_Harness> createState() => _HarnessState();
}

class _HarnessState extends State<_Harness> {
  final labels = List.of(_labels);

  @override
  Widget build(BuildContext context) {
    Widget grid = ReorderableFlexGrid(
      enabled: widget.enabled,
      controller: widget.controller,
      onReorderStart: widget.onReorderStart,
      onReorderEnd: widget.onReorderEnd,
      onReorder: (oldIndex, newIndex) {
        widget.onReorder?.call(oldIndex, newIndex);
        if (widget.applyReorder) {
          setState(() => labels.insert(newIndex, labels.removeAt(oldIndex)));
        }
      },
      children: [
        for (final label in labels)
          ReorderableGridItem(
            key: ValueKey(label),
            draggable: !widget.notDraggable.contains(label),
            child: Center(child: Text(label)),
          ),
      ],
    );
    if (widget.width != null) {
      grid = Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: widget.width, child: grid),
      );
    }
    return MaterialApp(home: Scaffold(appBar: widget.appBar, body: grid));
  }
}

/// Long-presses the tile labelled [label], moves the pointer by [by], and
/// releases it.
Future<void> _drag(WidgetTester tester, String label, Offset by) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text(label)));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  await gesture.moveBy(by);
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

Offset _topLeftOf(WidgetTester tester, String label) =>
    tester.getTopLeft(find.byKey(ValueKey(label)));

void main() {
  testWidgets('lays out items from their own constraints, not the screen', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness(width: 300));

    expect(
      tester.getSize(find.byKey(const ValueKey('A'))),
      const Size(150, 150),
    );
    expect(_topLeftOf(tester, 'B'), const Offset(150, 0));
    expect(_topLeftOf(tester, 'C'), const Offset(0, 150));
  });

  testWidgets('dragging A onto B moves A to index 1', (tester) async {
    final calls = <(int, int)>[];
    await tester.pumpWidget(
      _Harness(onReorder: (from, to) => calls.add((from, to))),
    );

    await _drag(tester, 'A', const Offset(400, 0));

    expect(calls, [(0, 1)]);
    expect(_topLeftOf(tester, 'B'), Offset.zero);
    expect(_topLeftOf(tester, 'A'), const Offset(400, 0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('dragged copy stays under the pointer on every frame', (
    tester,
  ) async {
    await tester.pumpWidget(
      _Harness(appBar: AppBar(title: const Text('Grid'))),
    );

    var pointer = tester.getCenter(find.text('A'));
    final gesture = await tester.startGesture(pointer);
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));

    // The copy in the overlay is painted last, so it is the last match. It
    // was grabbed at its center, and scaling keeps the center in place.
    for (var frame = 0; frame < 8; frame++) {
      pointer += const Offset(10, 5);
      await gesture.moveTo(pointer);
      await tester.pump(const Duration(milliseconds: 16));
      expect(
        tester.getCenter(find.text('A').last),
        offsetMoreOrLessEquals(pointer),
        reason: 'frame $frame',
      );
    }

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('drop target accounts for space above the grid', (tester) async {
    final calls = <(int, int)>[];
    await tester.pumpWidget(
      _Harness(
        appBar: AppBar(title: const Text('Grid')),
        onReorder: (from, to) => calls.add((from, to)),
      ),
    );

    // The pointer ends 450px into the grid, over C.
    await _drag(tester, 'A', const Offset(0, 250));

    expect(calls, [(0, 2)]);
  });

  testWidgets('dragging below the last item moves it to the end', (
    tester,
  ) async {
    final calls = <(int, int)>[];
    await tester.pumpWidget(
      _Harness(width: 200, onReorder: (from, to) => calls.add((from, to))),
    );

    // Tiles are 100x100, so the grid is 300px tall.
    await _drag(tester, 'B', const Offset(0, 400));

    expect(calls, [(1, 5)]);
  });

  testWidgets('long press without moving keeps the order', (tester) async {
    final calls = <(int, int)>[];
    final starts = <int>[];
    final ends = <int>[];
    await tester.pumpWidget(
      _Harness(
        onReorder: (from, to) => calls.add((from, to)),
        onReorderStart: starts.add,
        onReorderEnd: ends.add,
      ),
    );

    await _drag(tester, 'A', Offset.zero);

    expect(calls, isEmpty);
    expect(starts, [0]);
    expect(ends, [0]);
  });

  testWidgets('snaps back when the parent does not apply the reorder', (
    tester,
  ) async {
    await tester.pumpWidget(const _Harness(applyReorder: false));

    await _drag(tester, 'A', const Offset(400, 0));

    expect(_topLeftOf(tester, 'A'), Offset.zero);
    expect(_topLeftOf(tester, 'B'), const Offset(400, 0));
  });

  testWidgets('items with draggable: false cannot be picked up', (
    tester,
  ) async {
    final starts = <int>[];
    await tester.pumpWidget(
      _Harness(notDraggable: const {'A'}, onReorderStart: starts.add),
    );

    await _drag(tester, 'A', const Offset(400, 0));

    expect(starts, isEmpty);
    expect(_topLeftOf(tester, 'A'), Offset.zero);
  });

  testWidgets('enabled: false disables dragging', (tester) async {
    final starts = <int>[];
    await tester.pumpWidget(
      _Harness(enabled: false, onReorderStart: starts.add),
    );

    await _drag(tester, 'A', const Offset(400, 0));

    expect(starts, isEmpty);
  });

  testWidgets('a drag starts after longPressDelay, not before', (
    tester,
  ) async {
    Future<List<int>> holdFor(Duration hold, {Duration? delay}) async {
      final starts = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: ReorderableFlexGrid(
            longPressDelay: delay ?? const Duration(milliseconds: 300),
            onReorderStart: starts.add,
            onReorder: (_, __) {},
            children: [
              ReorderableGridItem(
                  key: const ValueKey('A'), child: const Text('A')),
            ],
          ),
        ),
      );
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('A')),
      );
      await tester.pump(hold);
      await gesture.up();
      await tester.pumpAndSettle();
      return starts;
    }

    expect(await holdFor(const Duration(milliseconds: 250)), isEmpty);
    expect(await holdFor(const Duration(milliseconds: 350)), [0]);
    expect(
      await holdFor(
        const Duration(milliseconds: 350),
        delay: const Duration(milliseconds: 600),
      ),
      isEmpty,
    );
  });

  testWidgets('a quick tap does not start a drag', (tester) async {
    final starts = <int>[];
    await tester.pumpWidget(_Harness(onReorderStart: starts.add));

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();

    expect(starts, isEmpty);
  });

  testWidgets('scrolls when dragging near the bottom edge', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_Harness(controller: controller));

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('A')),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(const Offset(200, 595));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(controller.offset, greaterThan(0));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('removing the dragged item mid-drag cancels the drag', (
    tester,
  ) async {
    final calls = <(int, int)>[];
    Widget build(List<String> labels) => MaterialApp(
          home: ReorderableFlexGrid(
            onReorder: (from, to) => calls.add((from, to)),
            children: [
              for (final label in labels)
                ReorderableGridItem(key: ValueKey(label), child: Text(label)),
            ],
          ),
        );

    await tester.pumpWidget(build(_labels));
    final gesture = await tester.startGesture(
      tester.getCenter(find.text('A')),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(400, 0));
    await tester.pump();

    await tester.pumpWidget(build(_labels.sublist(1)));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls, isEmpty);
    expect(find.text('A'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('grids are independent of each other', (tester) async {
    // Regression test: grids used to share one global stream that the first
    // disposed grid closed.
    Widget build({required bool showFirst}) => MaterialApp(
          home: Column(
            children: [
              if (showFirst)
                Expanded(
                  child: ReorderableFlexGrid(
                    key: const ValueKey('first'),
                    onReorder: (_, __) {},
                    children: [
                      ReorderableGridItem(
                        key: const ValueKey('x'),
                        child: const Text('X'),
                      ),
                    ],
                  ),
                ),
              const Expanded(child: _Harness()),
            ],
          ),
        );

    await tester.pumpWidget(build(showFirst: true));
    await tester.pumpWidget(build(showFirst: false));
    expect(tester.takeException(), isNull);

    final b = tester.getTopLeft(find.byKey(const ValueKey('B')));
    await _drag(tester, 'A', const Offset(400, 0));
    expect(tester.getTopLeft(find.byKey(const ValueKey('A'))), b);
  });

  testWidgets('mixed sizes do not swap back and forth under a still pointer', (
    tester,
  ) async {
    final calls = <(int, int)>[];
    await tester.pumpWidget(
      MaterialApp(
        home: ReorderableFlexGrid(
          onReorder: (from, to) => calls.add((from, to)),
          children: [
            ReorderableGridItem(
                key: const ValueKey('A'), child: const Text('A')),
            ReorderableGridItem(
                key: const ValueKey('B'), child: const Text('B')),
            ReorderableGridItem(
              key: const ValueKey('W'),
              widthFactor: 1,
              aspectRatio: 4,
              child: const Text('W'),
            ),
          ],
        ),
      ),
    );

    // W spans y 400–600. Moving A there pushes W up to y 400–600 again, still
    // under the pointer, which must not move A back.
    final gesture = await tester.startGesture(const Offset(200, 200));
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await gesture.moveTo(const Offset(200, 500));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 2));
    await tester.pump();
    await gesture.moveBy(const Offset(0, 2));
    await tester.pumpAndSettle();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls, [(0, 2)]);
  });

  testWidgets('duplicate keys are reported', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: ReorderableFlexGrid(
          onReorder: (_, __) {},
          children: [
            for (var i = 0; i < 2; i++)
              ReorderableGridItem(
                key: const ValueKey('same'),
                child: const SizedBox(),
              ),
          ],
        ),
      ),
    );

    expect(tester.takeException(), isFlutterError);
  });
}
