import 'dart:ui' show lerpDouble;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import 'flex_grid_layout.dart';
import 'reorderable_grid_item.dart';

/// Called when the user drops an item at a new position.
///
/// [newIndex] is the item's index in the reordered list, so the change can be
/// applied with:
///
/// ```dart
/// items.insert(newIndex, items.removeAt(oldIndex));
/// ```
typedef ReorderableFlexGridCallback = void Function(int oldIndex, int newIndex);

/// Wraps the copy of an item that follows the pointer while it is dragged.
///
/// [animation] runs from 0 to 1 when the item is lifted and back to 0 while
/// it settles into its slot after being dropped.
typedef ReorderableFlexGridProxyDecorator = Widget Function(
  Widget child,
  int index,
  Animation<double> animation,
);

/// A vertically scrolling grid of [ReorderableGridItem]s that the user can
/// reorder by dragging.
///
/// Unlike a regular grid, items do not have to share a size: each item takes a
/// fraction of the row ([ReorderableGridItem.widthFactor]) and has its own
/// height, so half-width, third-width and full-width tiles can be mixed.
///
/// The grid does not keep the order itself. When the user drops an item,
/// [onReorder] is called, and the parent is expected to rebuild the grid with
/// [children] in the new order:
///
/// ```dart
/// ReorderableFlexGrid(
///   onReorder: (oldIndex, newIndex) {
///     setState(() => items.insert(newIndex, items.removeAt(oldIndex)));
///   },
///   children: [
///     for (final item in items)
///       ReorderableGridItem(
///         key: ValueKey(item.id),
///         widthFactor: item.wide ? 1 : 0.5,
///         child: ItemCard(item),
///       ),
///   ],
/// )
/// ```
///
/// All items are built at once, so the grid suits dashboards and settings
/// screens with a moderate number of tiles rather than very long lists.
class ReorderableFlexGrid extends StatefulWidget {
  /// Creates a reorderable grid.
  const ReorderableFlexGrid({
    super.key,
    required this.children,
    required this.onReorder,
    this.onReorderStart,
    this.onReorderEnd,
    this.spacing = 0,
    this.runSpacing = 0,
    this.padding,
    this.controller,
    this.physics,
    this.enabled = true,
    this.longPressToDrag = true,
    this.longPressDelay = const Duration(milliseconds: 300),
    this.animationDuration = const Duration(milliseconds: 250),
    this.animationCurve = Curves.easeInOut,
    this.proxyDecorator,
    this.autoScrollEdgeExtent = 48,
    this.autoScrollVelocityScalar = 50,
  })  : assert(spacing >= 0),
        assert(runSpacing >= 0),
        assert(autoScrollEdgeExtent >= 0);

  /// The items of the grid, in display order. Each needs a unique key.
  final List<ReorderableGridItem> children;

  /// Called when an item is dropped at a different index.
  final ReorderableFlexGridCallback onReorder;

  /// Called with the item's index when a drag starts.
  final ValueChanged<int>? onReorderStart;

  /// Called with the item's final index as soon as it is released.
  final ValueChanged<int>? onReorderEnd;

  /// Horizontal gap between items in a row.
  final double spacing;

  /// Vertical gap between rows.
  final double runSpacing;

  /// Padding around the grid, inside the scroll view.
  final EdgeInsetsGeometry? padding;

  /// Controls the grid's scroll position.
  final ScrollController? controller;

  /// How the scroll view responds to user input.
  final ScrollPhysics? physics;

  /// Whether items can be dragged. Set to false to lock the layout, for
  /// example outside an "edit" mode.
  final bool enabled;

  /// Whether a drag starts after a long press (true) or as soon as the pointer
  /// moves (false).
  ///
  /// Keep this true on touch devices, where an immediate drag would compete
  /// with scrolling.
  final bool longPressToDrag;

  /// How long the pointer has to stay down before a drag starts, when
  /// [longPressToDrag] is true.
  ///
  /// Defaults to 300 milliseconds, a little quicker than the platform's
  /// long-press timeout ([kLongPressTimeout], 500 milliseconds). If the
  /// pointer moves before the delay is up, the gesture becomes a scroll
  /// instead.
  final Duration longPressDelay;

  /// Duration of the animations that move items aside and settle the dropped
  /// item.
  final Duration animationDuration;

  /// Curve of the animations that move items aside.
  final Curve animationCurve;

  /// Customizes the appearance of the dragged item. Defaults to a slight
  /// scale-up.
  ///
  /// The dragged item is shown in an [Overlay], with the themes and text style
  /// from around the grid. The default decorator does not add a Material
  /// widget, so if tiles use ink effects (such as `InkWell`) without a Material
  /// of their own, wrap the proxy in one:
  ///
  /// ```dart
  /// proxyDecorator: (child, index, animation) =>
  ///     Material(type: MaterialType.transparency, child: child),
  /// ```
  final ReorderableFlexGridProxyDecorator? proxyDecorator;

  /// How close to the top or bottom edge of the viewport the pointer has to be
  /// for the grid to start scrolling.
  final double autoScrollEdgeExtent;

  /// Scales the auto-scroll speed. See
  /// [EdgeDraggingAutoScroller.velocityScalar].
  final double autoScrollVelocityScalar;

  @override
  State<ReorderableFlexGrid> createState() => _ReorderableFlexGridState();
}

class _ReorderableFlexGridState extends State<ReorderableFlexGrid>
    with SingleTickerProviderStateMixin {
  final GlobalKey _contentKey = GlobalKey();

  late final AnimationController _proxyController;

  MultiDragGestureRecognizer? _recognizer;
  EdgeDraggingAutoScroller? _autoScroller;
  OverlayEntry? _proxyEntry;

  /// Themes (text style, icon theme, app theme, ...) around the grid, so the
  /// drag proxy in the overlay looks the same as the tile it was lifted from.
  CapturedThemes? _capturedThemes;

  /// Width of the content area, recorded during the last layout.
  double _contentWidth = 0;

  // State of the current drag. [_order] is non-null from the moment an item is
  // lifted until it has settled after being dropped.
  List<Key>? _order;
  Key? _dragKey;
  Size _dragSize = Size.zero;
  Offset _pointer = Offset.zero;
  Offset _pointerInItem = Offset.zero;

  /// The item that was just moved aside. It is ignored as a target until the
  /// pointer leaves it, so items of different sizes don't keep swapping back
  /// and forth under a still pointer.
  Key? _lastDisplacedKey;

  bool _dropping = false;
  double _dropStartValue = 1;
  Offset _dropFrom = Offset.zero;
  Offset _dropTo = Offset.zero;

  @override
  void initState() {
    super.initState();
    _proxyController = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
  }

  @override
  void didUpdateWidget(covariant ReorderableFlexGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    _proxyController.duration = widget.animationDuration;

    final order = _order;
    if (order == null) return;
    final keys = [for (final item in widget.children) item.key!];
    if (!keys.contains(_dragKey)) {
      // The dragged item was removed by the parent.
      _resetDrag();
      return;
    }
    // Keep the in-progress order for items that still exist and append any
    // new ones.
    final keySet = keys.toSet();
    final kept = order.where(keySet.contains).toList();
    final keptSet = kept.toSet();
    _order = [...kept, ...keys.where((key) => !keptSet.contains(key))];
    // The proxy lives in the overlay, outside this subtree, so it can't be
    // marked dirty during this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _proxyEntry?.markNeedsBuild();
    });
  }

  @override
  void dispose() {
    _recognizer?.dispose();
    _autoScroller?.stopAutoScroll();
    _removeProxy();
    _proxyController.dispose();
    super.dispose();
  }

  // Item lookup -------------------------------------------------------------

  List<ReorderableGridItem> get _orderedItems {
    final order = _order;
    if (order == null) return widget.children;
    final byKey = {for (final item in widget.children) item.key!: item};
    return [for (final key in order) byKey[key]!];
  }

  ReorderableGridItem? _itemForKey(Key key) {
    for (final item in widget.children) {
      if (item.key == key) return item;
    }
    return null;
  }

  FlexGridLayout _computeLayout(List<ReorderableGridItem> items) {
    return FlexGridLayout.compute(
      items: items,
      width: _contentWidth,
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
    );
  }

  RenderBox? get _contentBox {
    final box = _contentKey.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box : null;
  }

  // Build -------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    assert(_debugCheckKeys());
    return SingleChildScrollView(
      controller: widget.controller,
      physics: widget.physics,
      padding: widget.padding,
      child: LayoutBuilder(
        builder: (context, constraints) {
          _contentWidth = constraints.maxWidth;
          final items = _orderedItems;
          final layout = _computeLayout(items);
          return SizedBox(
            key: _contentKey,
            width: _contentWidth,
            height: layout.height,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < items.length; i++)
                  AnimatedPositioned.fromRect(
                    key: ValueKey<Key>(items[i].key!),
                    rect: layout.rects[i],
                    duration: widget.animationDuration,
                    curve: widget.animationCurve,
                    child: _buildItem(items[i]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildItem(ReorderableGridItem item) {
    final key = item.key!;
    // The tree shape stays the same whether or not the item is being dragged
    // or dragging is enabled, so the item's state is never lost.
    return Listener(
      onPointerDown: (event) => _onPointerDown(event, key),
      child: Visibility.maintain(
        visible: key != _dragKey,
        child: item,
      ),
    );
  }

  bool _debugCheckKeys() {
    final seen = <Key>{};
    for (final item in widget.children) {
      if (!seen.add(item.key!)) {
        throw FlutterError.fromParts([
          ErrorSummary('Duplicate keys in ReorderableFlexGrid children.'),
          ErrorDescription(
            'The key ${item.key} is used by more than one ReorderableGridItem.',
          ),
          ErrorHint('Give every item a key that is unique among its siblings.'),
        ]);
      }
    }
    return true;
  }

  // Drag lifecycle ----------------------------------------------------------

  void _onPointerDown(PointerDownEvent event, Key key) {
    if (!widget.enabled || _order != null) return;
    if (!(_itemForKey(key)?.draggable ?? false)) return;

    _recognizer?.dispose();
    _recognizer = (widget.longPressToDrag
        ? DelayedMultiDragGestureRecognizer(
            delay: widget.longPressDelay,
            debugOwner: this,
          )
        : ImmediateMultiDragGestureRecognizer(debugOwner: this))
      ..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)
      ..onStart = (position) => _startDrag(key, position);
    _recognizer!.addPointer(event);
  }

  Drag? _startDrag(Key key, Offset position) {
    if (!mounted || !widget.enabled || _order != null) return null;
    final index = widget.children.indexWhere((item) => item.key == key);
    final content = _contentBox;
    if (index < 0 || content == null) return null;

    final rect = _computeLayout(widget.children).rects[index];
    setState(() {
      _order = [for (final item in widget.children) item.key!];
      _dragKey = key;
      _dragSize = rect.size;
      _pointer = position;
      _pointerInItem = position - content.localToGlobal(rect.topLeft);
      _lastDisplacedKey = null;
      _dropping = false;
    });

    _autoScroller = EdgeDraggingAutoScroller(
      Scrollable.of(_contentKey.currentContext!),
      onScrollViewScrolled: _updateTarget,
      velocityScalar: widget.autoScrollVelocityScalar,
    );
    final overlay = Overlay.of(context, debugRequiredFor: widget);
    _capturedThemes =
        InheritedTheme.capture(from: context, to: overlay.context);
    _proxyEntry = OverlayEntry(builder: _buildProxy);
    overlay.insert(_proxyEntry!);
    _proxyController.forward(from: 0);

    widget.onReorderStart?.call(index);
    return _GridDrag(
      onUpdate: _onDragUpdate,
      onEnd: (_) => _onDragEnd(commit: true),
      onCancel: () => _onDragEnd(commit: false),
    );
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_order == null || _dropping) return;
    _pointer += details.delta;
    _proxyEntry?.markNeedsBuild();
    _autoScroller?.startAutoScrollIfNecessary(
      Rect.fromCenter(
        center: _pointer,
        width: 1,
        height: widget.autoScrollEdgeExtent * 2,
      ),
    );
    _updateTarget();
  }

  /// Moves the dragged item to the slot under the pointer, if any.
  void _updateTarget() {
    final order = _order;
    final content = _contentBox;
    if (order == null || _dropping || content == null) return;

    final layout = _computeLayout(_orderedItems);
    final local = content.globalToLocal(_pointer);
    var target = layout.indexAt(local);
    if (target == null && local.dy >= layout.height && order.isNotEmpty) {
      target = order.length - 1;
    }
    final targetKey = target == null ? null : order[target];
    if (targetKey != _lastDisplacedKey) _lastDisplacedKey = null;
    if (target == null ||
        targetKey == _dragKey ||
        targetKey == _lastDisplacedKey) {
      return;
    }

    setState(() {
      order
        ..remove(_dragKey)
        ..insert(target!, _dragKey!);
      _lastDisplacedKey = targetKey;
    });
  }

  void _onDragEnd({required bool commit}) {
    final content = _contentBox;
    if (_order == null || _dropping) return;
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;

    if (!commit) {
      _order = [for (final item in widget.children) item.key!];
    }
    final finalIndex = _order!.indexOf(_dragKey!);

    if (content == null) {
      _completeDrop(commit: commit);
      return;
    }
    final slot = _computeLayout(_orderedItems).rects[finalIndex];
    setState(() {
      _dropping = true;
      _dropStartValue = _proxyController.value;
      _dropFrom = _pointer - _pointerInItem;
      _dropTo = content.localToGlobal(slot.topLeft);
    });
    widget.onReorderEnd?.call(finalIndex);

    if (_proxyController.value == 0) {
      _completeDrop(commit: commit);
    } else {
      _proxyController
          .reverse()
          .whenCompleteOrCancel(() => _completeDrop(commit: commit));
    }
  }

  void _completeDrop({required bool commit}) {
    if (!mounted || _order == null) return;
    final key = _dragKey!;
    final oldIndex = widget.children.indexWhere((item) => item.key == key);
    final newIndex = _order!.indexOf(key);
    _resetDrag();
    if (commit && oldIndex != newIndex && oldIndex >= 0) {
      widget.onReorder(oldIndex, newIndex);
    }
  }

  /// Clears the drag state. Until the parent rebuilds with a new order, the
  /// grid shows [ReorderableFlexGrid.children] as given.
  void _resetDrag() {
    _autoScroller?.stopAutoScroll();
    _autoScroller = null;
    _removeProxy();
    // stop() rather than resetting the value: this can run while the parent
    // is building, when the proxy must not be notified. The next drag starts
    // the controller from 0 anyway.
    _proxyController.stop();
    setState(() {
      _order = null;
      _dragKey = null;
      _lastDisplacedKey = null;
      _dropping = false;
    });
  }

  // Drag proxy --------------------------------------------------------------

  void _removeProxy() {
    _proxyEntry
      ?..remove()
      ..dispose();
    _proxyEntry = null;
  }

  Widget _buildProxy(BuildContext overlayContext) {
    final key = _dragKey;
    final item = key == null ? null : _itemForKey(key);
    if (item == null) return const SizedBox.shrink();

    // The overlay's own box, not overlayContext.findRenderObject(): that finds
    // the first render object below the entry, which is the proxy itself, so
    // positions would be taken relative to where the proxy was last frame and
    // the proxy would jump between the pointer and the top-left corner.
    final overlayBox =
        Overlay.of(overlayContext).context.findRenderObject() as RenderBox?;
    final index = _order?.indexOf(key!) ?? 0;
    final decorator = widget.proxyDecorator ?? _defaultProxyDecorator;

    return AnimatedBuilder(
      animation: _proxyController,
      child: _capturedThemes?.wrap(
            decorator(item, index, _proxyController.view),
          ) ??
          decorator(item, index, _proxyController.view),
      builder: (context, child) {
        Offset global;
        if (_dropping) {
          final t = _dropStartValue == 0
              ? 0.0
              : _proxyController.value / _dropStartValue;
          global = Offset.lerp(_dropTo, _dropFrom, t)!;
        } else {
          global = _pointer - _pointerInItem;
        }
        final local = overlayBox?.globalToLocal(global) ?? global;
        return Positioned(
          left: local.dx,
          top: local.dy,
          width: _dragSize.width,
          height: _dragSize.height,
          child: IgnorePointer(child: child),
        );
      },
    );
  }

  static Widget _defaultProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = Curves.easeOut.transform(animation.value);
        return Transform.scale(scale: lerpDouble(1, 1.05, t)!, child: child);
      },
    );
  }
}

/// Forwards pointer events of an active drag to the grid.
class _GridDrag implements Drag {
  _GridDrag({
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
  });

  final GestureDragUpdateCallback onUpdate;
  final GestureDragEndCallback onEnd;
  final VoidCallback onCancel;

  @override
  void update(DragUpdateDetails details) => onUpdate(details);

  @override
  void end(DragEndDetails details) => onEnd(details);

  @override
  void cancel() => onCancel();
}
