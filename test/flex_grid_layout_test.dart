import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';
import 'package:reorderable_flex_grid/src/flex_grid_layout.dart';

ReorderableGridItem _item(
  double widthFactor, {
  double aspectRatio = 1,
  double? height,
}) {
  return ReorderableGridItem(
    key: UniqueKey(),
    widthFactor: widthFactor,
    aspectRatio: aspectRatio,
    height: height,
    child: const SizedBox(),
  );
}

void main() {
  test('packs items into rows and wraps when a row is full', () {
    final layout = FlexGridLayout.compute(
      items: [_item(0.5), _item(0.5), _item(1, aspectRatio: 2), _item(0.5)],
      width: 400,
    );

    expect(layout.rects, [
      const Rect.fromLTWH(0, 0, 200, 200),
      const Rect.fromLTWH(200, 0, 200, 200),
      const Rect.fromLTWH(0, 200, 400, 200),
      const Rect.fromLTWH(0, 400, 200, 200),
    ]);
    expect(layout.height, 600);
  });

  test('wraps a half item that follows a lone half item before a full one', () {
    final layout = FlexGridLayout.compute(
      items: [_item(0.5), _item(1, aspectRatio: 4), _item(0.5)],
      width: 400,
    );

    expect(layout.rects[1], const Rect.fromLTWH(0, 200, 400, 100));
    expect(layout.rects[2], const Rect.fromLTWH(0, 300, 200, 200));
  });

  test('fits three thirds on one row despite floating point error', () {
    final layout = FlexGridLayout.compute(
      items: [_item(1 / 3), _item(1 / 3), _item(1 / 3)],
      width: 300,
    );

    expect(layout.rects.map((r) => r.top), everyElement(0));
    expect(layout.height, closeTo(100, 1e-9));
  });

  test('row height is the tallest item in the row', () {
    final layout = FlexGridLayout.compute(
      items: [_item(0.5, height: 50), _item(0.5, height: 120), _item(1)],
      width: 400,
    );

    expect(layout.rects[2].top, 120);
  });

  test('spacing keeps rows exactly as wide as the grid', () {
    final layout = FlexGridLayout.compute(
      items: [_item(0.5), _item(0.5), _item(1, height: 10)],
      width: 410,
      spacing: 10,
      runSpacing: 20,
    );

    expect(layout.rects[0], const Rect.fromLTWH(0, 0, 200, 200));
    expect(layout.rects[1], const Rect.fromLTWH(210, 0, 200, 200));
    expect(layout.rects[2], const Rect.fromLTWH(0, 220, 410, 10));
    expect(layout.height, 230);
  });

  test('empty grid has no height', () {
    final layout = FlexGridLayout.compute(items: const [], width: 400);
    expect(layout.height, 0);
    expect(layout.indexAt(Offset.zero), isNull);
  });
}
