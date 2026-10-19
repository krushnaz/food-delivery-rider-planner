import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_planner/domain/entities/delivery_order.dart';
import 'package:rider_planner/domain/entities/planner_data.dart';
import 'package:rider_planner/domain/repositories/order_repository.dart';
import 'package:rider_planner/domain/services/route_planner.dart';
import 'package:rider_planner/domain/usecases/load_orders.dart';
import 'package:rider_planner/presentation/plan/plan_bloc.dart';
import 'package:rider_planner/presentation/plan/plan_event.dart';
import 'package:rider_planner/presentation/plan/plan_state.dart';

class MockOrderRepository implements OrderRepository {
  final PlannerData? dataToReturn;
  final Exception? exceptionToThrow;

  MockOrderRepository({this.dataToReturn, this.exceptionToThrow});

  @override
  Future<PlannerData> loadPlannerData() async {
    if (exceptionToThrow != null) throw exceptionToThrow!;
    return dataToReturn!;
  }
}

void main() {
  const sampleOrders = [
    DeliveryOrder(
      id: 'A',
      priority: 'normal',
      points: 1,
      deadlineMinute: 20,
    ),
    DeliveryOrder(
      id: 'B',
      priority: 'vip',
      points: 3,
      deadlineMinute: 12,
    ),
  ];

  const samplePlannerData = PlannerData(
    handoverMinutes: 2,
    orders: sampleOrders,
    newOrders: [],
    travelMinutes: {
      'HUB': {'A': 10, 'B': 5},
      'A': {'B': 8},
      'B': {'A': 8},
    },
  );

  group('PlanBloc Unit & Bloc Tests', () {
    test('initial state has PlanStatus.initial', () {
      final bloc = PlanBloc(
        loadOrders: LoadOrders(MockOrderRepository(dataToReturn: samplePlannerData)),
        routePlanner: RoutePlanner(),
      );
      expect(bloc.state.status, PlanStatus.initial);
      expect(bloc.state.data, isNull);
      expect(bloc.state.plan, isNull);
      bloc.close();
    });

    blocTest<PlanBloc, PlanState>(
      'emits [loading, loaded] when LoadPlannerData succeeds',
      build: () => PlanBloc(
        loadOrders: LoadOrders(MockOrderRepository(dataToReturn: samplePlannerData)),
        routePlanner: RoutePlanner(),
      ),
      act: (bloc) => bloc.add(const LoadPlannerData()),
      expect: () => [
        const PlanState(status: PlanStatus.loading),
        const PlanState(status: PlanStatus.loaded, data: samplePlannerData),
      ],
    );

    blocTest<PlanBloc, PlanState>(
      'emits [loading, failure] when LoadPlannerData fails',
      build: () => PlanBloc(
        loadOrders: LoadOrders(
          MockOrderRepository(exceptionToThrow: Exception('Disk read error')),
        ),
        routePlanner: RoutePlanner(),
      ),
      act: (bloc) => bloc.add(const LoadPlannerData()),
      expect: () => [
        const PlanState(status: PlanStatus.loading),
        predicate<PlanState>(
          (state) =>
              state.status == PlanStatus.failure &&
              state.errorMessage!.contains('Disk read error'),
        ),
      ],
    );

    blocTest<PlanBloc, PlanState>(
      'emits [planning, planned] when CalculateRoute is called on loaded data',
      build: () => PlanBloc(
        loadOrders: LoadOrders(MockOrderRepository(dataToReturn: samplePlannerData)),
        routePlanner: RoutePlanner(),
      ),
      seed: () => const PlanState(
        status: PlanStatus.loaded,
        data: samplePlannerData,
      ),
      act: (bloc) => bloc.add(const CalculateRoute()),
      expect: () => [
        const PlanState(
          status: PlanStatus.planning,
          data: samplePlannerData,
        ),
        predicate<PlanState>(
          (state) =>
              state.status == PlanStatus.planned &&
              state.plan != null &&
              state.plan!.routeIds.isNotEmpty,
        ),
      ],
    );

    blocTest<PlanBloc, PlanState>(
      'emits [failure] when CalculateRoute is triggered without data',
      build: () => PlanBloc(
        loadOrders: LoadOrders(MockOrderRepository(dataToReturn: samplePlannerData)),
        routePlanner: RoutePlanner(),
      ),
      act: (bloc) => bloc.add(const CalculateRoute()),
      expect: () => [
        const PlanState(
          status: PlanStatus.failure,
          errorMessage: 'Load the orders before planning the route.',
        ),
      ],
    );
  });
}
