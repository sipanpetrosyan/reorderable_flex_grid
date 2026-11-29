import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid/reorderable_flex_grid.dart';
import 'package:reorderable_flex_grid_example/main.dart';

void main() {
  testWidgets('example shows the dashboard grid', (tester) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.byType(ReorderableFlexGrid), findsOneWidget);
    expect(find.text('Revenue'), findsOneWidget);
  });
}
