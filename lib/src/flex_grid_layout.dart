import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'reorderable_grid_item.dart';

/// Row-packing layout used by `ReorderableFlexGrid`.
///
/// Items are placed left to right. When the next item's width factor would
/// push the row past the full width, it starts a new row. A row is as tall as
/// its tallest item, and items are aligned to the top of their row.
@immutable
class FlexGridLayout {
  const FlexGridLayout._(this.rects, this.height, this._rowStarts);

  /// Lays out [items] in a box [width] pixels wide.
  ///
  /// [spacing] is the horizontal gap between items in a row and [runSpacing]
  /// the vertical gap between rows. Widths are chosen so that items whose
  /// width factors add up to 1 fill the row exactly, gaps included.
  factory FlexGridLayout.compute({
    required List<ReorderableGridItem> items,
    required double width,
    double spacing = 0,
    double runSpacing = 0,
  }) {
    // Width factors such as 1/3 do not add up to exactly 1 in floating point.
    const epsilon = 1e-6;

    final rects = <Rect>[];
    final rowStarts = <int>[];
    var rowFactor = 0.0;
    var rowHeight = 0.0;
    var x = 0.0;
    var y = 0.0;
    var rowIsEmpty = true;

    for (final item in items) {
      if (!rowIsEmpty && rowFactor + item.widthFactor > 1 + epsilon) {
        y += rowHeight + runSpacing;
        x = 0;
        rowFactor = 0;
        rowHeight = 0;
        rowIsEmpty = true;
      }
      if (rowIsEmpty) rowStarts.add(rects.length);
      final itemWidth =
          math.max(0.0, item.widthFactor * (width + spacing) - spacing);
      final itemHeight = item.heightForWidth(itemWidth);
      rects.add(Rect.fromLTWH(x, y, itemWidth, itemHeight));

      x += itemWidth + spacing;
      rowFactor += item.widthFactor;
      rowHeight = math.max(rowHeight, itemHeight);
      rowIsEmpty = false;
    }

    return FlexGridLayout._(
      List.unmodifiable(rects),
      items.isEmpty ? 0 : y + rowHeight,
      List.unmodifiable(rowStarts),
    );
  }

  /// The rectangle of each item, in the same order as the input items.
  final List<Rect> rects;

  /// The total height of the laid out content.
  final double height;

  /// The index of the first item of each row, in ascending order.
  final List<int> _rowStarts;

  /// The index of the item containing [position], or null if there is none.
  int? indexAt(Offset position) {
    final row = _lastRowWhere((top) => top <= position.dy);
    if (row < 0) return null;
    for (var i = _rowStarts[row]; i < _rowEnd(row); i++) {
      if (rects[i].contains(position)) return i;
    }
    return null;
  }

  /// The first item of the row that contains the vertical [offset], counting
  /// the gap below a row as part of it.
  ///
  /// Together with [lastIndexBefore], this tells a lazily built grid which
  /// items to build for a range of offsets. For any `start < end`,
  /// `firstIndexAt(start) <= lastIndexBefore(end)` whenever there are items.
  int firstIndexAt(double offset) {
    if (_rowStarts.isEmpty) return 0;
    return _rowStarts[math.max(0, _lastRowWhere((top) => top <= offset))];
  }

  /// The last item of the last row that starts above the vertical [offset].
  ///
  /// When no row starts above [offset], this is the last item of the first
  /// row.
  int lastIndexBefore(double offset) {
    if (_rowStarts.isEmpty) return 0;
    return _rowEnd(math.max(0, _lastRowWhere((top) => top < offset))) - 1;
  }

  int _rowEnd(int row) =>
      row + 1 < _rowStarts.length ? _rowStarts[row + 1] : rects.length;

  /// The last row whose top satisfies [test], or -1 if none does. [test] must
  /// hold for a prefix of the rows, which is the case for any upper bound
  /// since row tops never decrease.
  int _lastRowWhere(bool Function(double top) test) {
    var low = 0;
    var high = _rowStarts.length - 1;
    var result = -1;
    while (low <= high) {
      final mid = (low + high) >> 1;
      if (test(rects[_rowStarts[mid]].top)) {
        result = mid;
        low = mid + 1;
      } else {
        high = mid - 1;
      }
    }
    return result;
  }
}
