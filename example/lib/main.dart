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
      home: const DashboardPage(),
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

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _editing = true;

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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          const Text('Edit'),
          Switch(
            value: _editing,
            onChanged: (value) => setState(() => _editing = value),
          ),
        ],
      ),
      body: ReorderableFlexGrid(
        enabled: _editing,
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
              child: _TileCard(tile: tile, editing: _editing),
            ),
        ],
      ),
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
