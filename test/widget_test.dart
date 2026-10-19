
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_planner/di/injection.dart';
import 'package:rider_planner/main.dart';
import 'package:rider_planner/domain/usecases/load_orders.dart';
void main() {
  setUp(() {
    // Register dependencies before creating the app.
    if (!getIt.isRegistered<LoadOrders>()) {
      configureDependencies();
    }
  });

  testWidgets('Rider Planner app launches successfully', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const RiderPlannerApp());

    // Let the initial screen render.
    await tester.pump();

    expect(find.byType(RiderPlannerApp), findsOneWidget);
  });
}
