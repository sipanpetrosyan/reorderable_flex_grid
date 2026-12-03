import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';

/// Counts how many times tile state is created, to tell whether tiles are
/// mounted lazily and keep their state when they move.
class _Probe extends StatefulWidget {
  const _Probe(this.label);

  final String label;

  static int created = 0;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    _Probe.created++;
  }

  @override
  Widget build(BuildContext context) => Center(child: Text(widget.label));
}

/// A grid of [count] quarter-width tiles built with
/// [ReorderableFlexGrid.builder]. On the default 800x600 surface with no
/// padding, each tile is a 200x200 square and there are four per row.
class _BuilderHarness extends StatefulWidget {
  const _BuilderHarness({
    required this.count,
    this.padding,
    this.controller,
    this.onReorder,
    this.onBuildItem,
  });

  final int count;
  final EdgeInsets? padding;
  final ScrollController? controller;
  final ReorderableFlexGridCallback? onReorder;
  final ValueChanged<int>? onBuildItem;

  @override
  State<_BuilderHarness> createState() => _BuilderHarnessState();
}

class _BuilderHarnessState extends State<_BuilderHarness> {
  late final labels = [for (var i = 0; i < widget.count; i++) '$i'];

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: ReorderableFlexGrid.builder(
        padding: widget.padding,
        controller: widget.controller,
        itemCount: labels.length,
        itemBuilder: (context, index) {
          widget.onBuildItem?.call(index);
          return ReorderableGridItem(
            key: ValueKey(labels[index]),
            widthFactor: 0.25,
            child: _Probe(labels[index]),
          );
        },
        onReorder: (oldIndex, newIndex) {
          widget.onReorder?.call(oldIndex, newIndex);
          setState(() => labels.insert(newIndex, labels.removeAt(oldIndex)));
        },
      ),
    );
  }
}

Future<TestGesture> _lift(WidgetTester tester, String label) async {
  final gesture = await tester.startGesture(tester.getCenter(find.text(label)));
  await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
  return gesture;
}

void main() {
  setUp(() => _Probe.created = 0);

  testWidgets('mounts only the tiles near the viewport', (tester) async {
    await tester.pumpWidget(const _BuilderHarness(count: 10000));

    // 3 visible rows plus the default cache extent, at 4 tiles per row.
    expect(_Probe.created, lessThan(40));
    expect(find.text('0'), findsOneWidget);
    expect(find.text('9999', skipOffstage: false), findsNothing);
  });

  testWidgets('builds each item once per configuration, not per frame', (
    tester,
  ) async {
    var builds = 0;
    await tester.pumpWidget(
      _BuilderHarness(count: 1000, onBuildItem: (_) => builds++),
    );
    expect(builds, 1000);

    final gesture = await _lift(tester, '0');
    for (var i = 0; i < 5; i++) {
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
    }
    expect(builds, 1000);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('drops at the right index after scrolling, with padding', (
    tester,
  ) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final calls = <(int, int)>[];
    await tester.pumpWidget(
      _BuilderHarness(
        count: 10000,
        padding: const EdgeInsets.all(20),
        controller: controller,
        onReorder: (from, to) => calls.add((from, to)),
      ),
    );

    // Tiles are 190x190. Scrolled by 1000, row 6 (items 24–27) spans content
    // y 1140–1330, which is 160–350 on screen.
    controller.jumpTo(1000);
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(const ValueKey('24'))),
        const Offset(20, 160));

    final gesture = await _lift(tester, '24');
    await gesture.moveBy(const Offset(190, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(calls, [(24, 25)]);
    expect(tester.getTopLeft(find.byKey(const ValueKey('24'))),
        const Offset(210, 160));
    expect(tester.takeException(), isNull);
  });

  testWidgets('tiles keep their state when they move', (tester) async {
    await tester.pumpWidget(const _BuilderHarness(count: 8));
    final created = _Probe.created;

    final gesture = await _lift(tester, '0');
    await gesture.moveBy(const Offset(600, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(find.byKey(const ValueKey('0'))),
        const Offset(600, 0));
    // Only the drag proxy, a separate copy in the overlay, was created.
    expect(_Probe.created, created + 1);
  });

  testWidgets('displaced tiles slide to their new position', (tester) async {
    await tester.pumpWidget(const _BuilderHarness(count: 8));

    final gesture = await _lift(tester, '0');
    await gesture.moveBy(const Offset(200, 0));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 125));

    final x = tester.getTopLeft(find.byKey(const ValueKey('1'))).dx;
    expect(x, greaterThan(0));
    expect(x, lessThan(200));

    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('1'))), Offset.zero);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('an empty builder grid builds', (tester) async {
    await tester.pumpWidget(const _BuilderHarness(count: 0));
    expect(tester.takeException(), isNull);
  });
}
