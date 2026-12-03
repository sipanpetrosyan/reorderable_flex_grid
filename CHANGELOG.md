## 1.1.0

* Add `ReorderableFlexGrid.builder`, which creates items from an item count and
  a builder, for grids with many items.
* The grid now builds only the tiles in or near the viewport, for both
  constructors. Tiles that scroll far out of view are disposed, as in a
  `ListView`. Use `AutomaticKeepAliveClientMixin` to keep a tile's state
  alive.
* Add `longPressDelay` to set how long the pointer has to be held before a
  drag starts.
* A drag now starts after a 300 ms long press instead of the platform's
  500 ms long-press timeout. Pass
  `longPressDelay: kLongPressTimeout` to keep the old timing.
* Finding the tile under the pointer during a drag no longer checks every
  tile, so dragging stays fast in large grids.

## 1.0.1

* Fix the version number in the README's installation snippet.

## 1.0.0

* First stable release. The API is now considered stable. 


## 0.2.1

* Add a demo GIF to the README and the pub.dev screenshots.


## 0.2.0

* The package now depends only on `package:flutter/widgets.dart`, not the
  deprecated `package:flutter/material.dart`.
* The dragged tile now keeps the theme and text style from around the grid.
* **Breaking:** the default `proxyDecorator` no longer wraps the dragged tile
  in a transparent `Material`. Tiles that use `InkWell` or other ink effects
  without their own `Material` need a `proxyDecorator` that adds one; see the
  `proxyDecorator` docs.

## 0.1.0

* Initial release.
* `ReorderableFlexGrid`: a scrolling grid of tiles with individual widths
  (`widthFactor`) and heights (`aspectRatio` or `height`) that can be
  reordered with drag and drop.
* Animated reflow while dragging, drop animation and auto-scrolling near the
  viewport edges.
* `spacing`, `runSpacing`, `padding`, `enabled`, per-item `draggable`,
  `longPressToDrag`, `proxyDecorator`, `onReorderStart` and `onReorderEnd`.
