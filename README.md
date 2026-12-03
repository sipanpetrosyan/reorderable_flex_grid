# reorderable_flex_grid

A Flutter grid whose tiles can have **different widths and heights** and can be
**reordered by drag and drop**. Use it for dashboards, home screens and
settings pages where some tiles span the whole row and others share it.

![Dragging tiles of different sizes to reorder them](https://raw.githubusercontent.com/sipanpetrosyan/reorderable_flex_grid/main/doc/demo.gif?v2)

- Mix half-, third- and full-width tiles, or any fraction in between.
- Each tile sets its height through an aspect ratio or a fixed height.
- Other tiles animate out of the way while you drag, and the dropped tile
  settles into its slot.
- The grid scrolls when you drag near its top or bottom edge.
- Only the tiles near the viewport are built, and `ReorderableFlexGrid.builder`
  handles grids with thousands of tiles.
- It's sized by its own constraints, not the screen, so it works inside
  padding, split views and side panels.
- No dependencies beyond Flutter.

## Getting started

```yaml
dependencies:
  reorderable_flex_grid: ^1.1.0
```

## Usage

The grid doesn't store the order itself. It calls `onReorder`, and you rebuild
it with the children in the new order, the same way `ReorderableListView`
works.

```dart
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final tiles = ['Revenue', 'Orders', 'Visitors', 'Activity'];

  @override
  Widget build(BuildContext context) {
    return ReorderableFlexGrid(
      padding: const EdgeInsets.all(12),
      spacing: 12,
      runSpacing: 12,
      onReorder: (oldIndex, newIndex) {
        setState(() => tiles.insert(newIndex, tiles.removeAt(oldIndex)));
      },
      children: [
        for (final tile in tiles)
          ReorderableGridItem(
            key: ValueKey(tile), // required, unique among the items
            widthFactor: tile == 'Revenue' ? 1 : 0.5,
            aspectRatio: tile == 'Revenue' ? 2 : 1,
            child: Card(child: Center(child: Text(tile))),
          ),
      ],
    );
  }
}
```

`newIndex` is the item's index in the reordered list, so
`list.insert(newIndex, list.removeAt(oldIndex))` is all you need. You don't
have to adjust the index as you do with `ReorderableListView`.

### Large grids

For long lists, use `ReorderableFlexGrid.builder`, which takes an item count
and a builder instead of a list:

```dart
ReorderableFlexGrid.builder(
  itemCount: photos.length,
  itemBuilder: (context, index) => ReorderableGridItem(
    key: ValueKey(photos[index].id),
    widthFactor: 1 / 3,
    child: PhotoTile(photos[index]),
  ),
  onReorder: (oldIndex, newIndex) {
    setState(() => photos.insert(newIndex, photos.removeAt(oldIndex)));
  },
)
```

To pack the rows, the grid needs every item's key and size, so `itemBuilder`
is called for each index whenever the grid is rebuilt. That only creates
widgets, which is cheap. Only the tiles in or near the viewport are mounted,
laid out and painted. Keep expensive work, such as decoding images, inside the
tile widgets rather than in `itemBuilder` itself.

### Item sizing

| `ReorderableGridItem` | Meaning |
| --- | --- |
| `widthFactor` | Fraction of the row the tile takes, in `(0, 1]`. Defaults to `0.5`. |
| `aspectRatio` | Width ÷ height, as in Flutter's `AspectRatio`. Defaults to `1`. |
| `height` | Fixed height. Overrides `aspectRatio`. |
| `draggable` | Set to `false` to pin a tile. Other tiles can still move around it. |

Tiles flow left to right and wrap when the next tile doesn't fit in the row.
A row is as tall as its tallest tile.

### Grid options

| `ReorderableFlexGrid` | Meaning |
| --- | --- |
| `spacing` / `runSpacing` | Gaps between tiles in a row and between rows. |
| `padding`, `controller`, `physics` | Passed to the underlying scroll view. |
| `enabled` | Turn dragging off, for example outside an "edit" mode. |
| `longPressToDrag` | `true` (default) needs a long press; `false` starts dragging immediately, which suits mouse input. |
| `longPressDelay` | How long to hold before a drag starts. Defaults to 300 ms. |
| `onReorderStart` / `onReorderEnd` | Hooks for haptics or UI changes. |
| `proxyDecorator` | Customize how the lifted tile looks. |
| `animationDuration` / `animationCurve` | Reflow and drop animation. |
| `autoScrollEdgeExtent` / `autoScrollVelocityScalar` | Edge auto-scroll tuning. |

### Custom drag appearance

```dart
ReorderableFlexGrid(
  proxyDecorator: (child, index, animation) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) => Material(
      elevation: 8 * animation.value,
      borderRadius: BorderRadius.circular(12),
      child: child,
    ),
    child: child,
  ),
  // ...
)
```

The dragged tile is drawn in an overlay. If your tiles use `InkWell` or other
ink effects without their own `Material` (or `Card`), give the proxy one, as
in the example above, or with
`Material(type: MaterialType.transparency, child: child)`.

## Notes

- Tiles that scroll far out of view are disposed, as in a `ListView`. Keep
  state that must survive scrolling outside the tiles, or use
  `AutomaticKeepAliveClientMixin`.
- The grid creates its own vertical scroll view. Give it bounded height, for
  example with `Expanded` or as a `Scaffold` body.

See [`example/`](example/lib/main.dart) for a complete dashboard with an
edit-mode toggle.
