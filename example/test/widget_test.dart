import 'package:flutter_test/flutter_test.dart';
import 'package:reorderable_flex_grid_example/main.dart';

void main() {
  testWidgets('example shows the dashboard grid', (tester) async {
    await tester.pumpWidget(const ExampleApp());

    expect(find.byType(DashboardGrid), findsOneWidget);
    expect(find.text('Revenue'), findsOneWidget);
  });

  testWidgets('the Builder tab shows the large grid', (tester) async {
    await tester.pumpWidget(const ExampleApp());

    await tester.tap(find.text('Builder'));
    await tester.pumpAndSettle();

    expect(find.text('Large grid (builder)'), findsOneWidget);
    expect(find.text('Tile 1'), findsOneWidget);
    expect(find.byType(LargeGrid), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
