import 'package:flutter/material.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';

void main() => runApp(const ExampleApp());

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reorderable Flex Grid',
      theme: ThemeData(colorSchemeSeed: Colors.indigo),
      home: const ExampleHome(),
    );
  }
}

class Tile {
  const Tile(this.id, this.title, this.color,
      {this.widthFactor = 0.5, this.aspectRatio = 1});

  final int id;
  final String title;
  final Color color;
  final double widthFactor;
  final double aspectRatio;
}

class ExampleHome extends StatefulWidget {
  const ExampleHome({super.key});

  @override
  State<ExampleHome> createState() => _ExampleHomeState();
}

class _ExampleHomeState extends State<ExampleHome> {
  int _page = 0;
  bool _editing = true;

  static const _titles = ['Dashboard', 'Large grid (builder)'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_page]),
        actions: [
          const Text('Edit'),
          Switch(
            value: _editing,
            onChanged: (value) => setState(() => _editing = value),
          ),
        ],
      ),
      // IndexedStack keeps each grid's order and scroll position while the
      // other one is shown.
      body: IndexedStack(
        index: _page,
        children: [
          DashboardGrid(editing: _editing),
          LargeGrid(editing: _editing),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _page,
        onDestinationSelected: (page) => setState(() => _page = page),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Children',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'Builder',
          ),
        ],
      ),
    );
  }
}

/// A small dashboard built from an explicit list with the default
/// [ReorderableFlexGrid] constructor.
class DashboardGrid extends StatefulWidget {
  const DashboardGrid({super.key, required this.editing});

  final bool editing;

  @override
  State<DashboardGrid> createState() => _DashboardGridState();
}

class _DashboardGridState extends State<DashboardGrid> {
  final List<Tile> _tiles = [
    const Tile(1, 'Revenue', Colors.indigo, widthFactor: 1, aspectRatio: 2.5),
    const Tile(2, 'Orders', Colors.teal),
    const Tile(3, 'Visitors', Colors.orange),
    const Tile(4, 'CPU', Colors.pink, widthFactor: 1 / 3),
    const Tile(5, 'Memory', Colors.purple, widthFactor: 1 / 3),
    const Tile(6, 'Disk', Colors.brown, widthFactor: 1 / 3),
    const Tile(7, 'Activity', Colors.blueGrey, widthFactor: 1, aspectRatio: 2),
    const Tile(8, 'Inbox', Colors.green),
    const Tile(9, 'Tasks', Colors.red),
  ];

  @override
  Widget build(BuildContext context) {
    return ReorderableFlexGrid(
      enabled: widget.editing,
      padding: const EdgeInsets.all(12),
      spacing: 12,
      runSpacing: 12,
      onReorder: (oldIndex, newIndex) {
        setState(() => _tiles.insert(newIndex, _tiles.removeAt(oldIndex)));
      },
      children: [
        for (final tile in _tiles)
          ReorderableGridItem(
            key: ValueKey(tile.id),
            widthFactor: tile.widthFactor,
            aspectRatio: tile.aspectRatio,
            child: _TileCard(tile: tile, editing: widget.editing),
          ),
      ],
    );
  }
}

/// A thousand tiles created on demand with [ReorderableFlexGrid.builder].
/// Only the tiles near the viewport are mounted.
class LargeGrid extends StatefulWidget {
  const LargeGrid({super.key, required this.editing});

  final bool editing;

  @override
  State<LargeGrid> createState() => _LargeGridState();
}

class _LargeGridState extends State<LargeGrid> {
  // Repeats a row of thirds, a row of halves and a full-width tile.
  static const _widths = [1 / 3, 1 / 3, 1 / 3, 0.5, 0.5, 1.0];

  final List<Tile> _tiles = [
    for (var i = 0; i < 1000; i++)
      Tile(
        i,
        'Tile ${i + 1}',
        Colors.primaries[i % Colors.primaries.length],
        widthFactor: _widths[i % _widths.length],
        aspectRatio: _widths[i % _widths.length] == 1 ? 3 : 1,
      ),
  ];

  @override
  Widget build(BuildContext context) {
    return ReorderableFlexGrid.builder(
      enabled: widget.editing,
      padding: const EdgeInsets.all(12),
      spacing: 12,
      runSpacing: 12,
      itemCount: _tiles.length,
      itemBuilder: (context, index) {
        final tile = _tiles[index];
        return ReorderableGridItem(
          key: ValueKey(tile.id),
          widthFactor: tile.widthFactor,
          aspectRatio: tile.aspectRatio,
          child: _TileCard(tile: tile, editing: widget.editing),
        );
      },
      onReorder: (oldIndex, newIndex) {
        setState(() => _tiles.insert(newIndex, _tiles.removeAt(oldIndex)));
      },
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard({required this.tile, required this.editing});

  final Tile tile;
  final bool editing;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      color: tile.color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text('Tapped ${tile.title}'))),
        child: Stack(
          children: [
            Center(
              child: Text(
                tile.title,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(color: Colors.white),
              ),
            ),
            if (editing)
              const Positioned(
                top: 8,
                right: 8,
                child: Icon(Icons.drag_indicator, color: Colors.white70),
              ),
          ],
        ),
      ),
    );
  }
}
