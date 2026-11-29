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
  const FlexGridLayout._(this.rects, this.height);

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
    );
  }

  /// The rectangle of each item, in the same order as the input items.
  final List<Rect> rects;

  /// The total height of the laid out content.
  final double height;

  /// The index of the item containing [position], or null if there is none.
  int? indexAt(Offset position) {
    for (var i = 0; i < rects.length; i++) {
      if (rects[i].contains(position)) return i;
    }
    return null;
  }
}
