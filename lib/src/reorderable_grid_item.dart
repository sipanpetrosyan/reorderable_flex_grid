import 'package:flutter/widgets.dart';

import 'reorderable_flex_grid.dart';

/// A tile placed inside a [ReorderableFlexGrid].
///
/// The grid gives every item a width of [widthFactor] times the available
/// width (minus spacing), and a height derived from [aspectRatio] or set
/// explicitly with [height]. Items flow left to right and wrap onto a new
/// row when the next item does not fit.
///
/// Every item needs a [key] that is unique among its siblings so the grid can
/// track it while it moves.
class ReorderableGridItem extends StatelessWidget {
  /// Creates a grid item.
  const ReorderableGridItem({
    required Key super.key,
    required this.child,
    this.widthFactor = 0.5,
    this.aspectRatio = 1.0,
    this.height,
    this.draggable = true,
  })  : assert(
          widthFactor > 0 && widthFactor <= 1,
          'widthFactor must be greater than 0 and at most 1.',
        ),
        assert(aspectRatio > 0, 'aspectRatio must be greater than 0.'),
        assert(height == null || height >= 0, 'height must not be negative.');

  /// The content of the tile.
  final Widget child;

  /// The fraction of the grid's width this item takes, in the range (0, 1].
  ///
  /// For example `0.5` puts two items on a row, `1 / 3` puts three, and `1`
  /// makes the item span the whole row.
  final double widthFactor;

  /// The ratio of width to height, as in [AspectRatio].
  ///
  /// A value of `16 / 9` produces a wide tile and `1.0` a square one.
  /// Ignored when [height] is set.
  final double aspectRatio;

  /// A fixed height for this item. Overrides [aspectRatio] when set.
  final double? height;

  /// Whether the user can pick this item up.
  ///
  /// Items that are not draggable can still be moved aside by other items.
  final bool draggable;

  /// The height of this item when it is laid out [width] pixels wide.
  double heightForWidth(double width) => height ?? width / aspectRatio;

  @override
  Widget build(BuildContext context) => child;
}
