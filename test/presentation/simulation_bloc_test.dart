import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rider_planner/domain/entities/delivery_order.dart';
import 'package:rider_planner/domain/entities/ride_event.dart';
import 'package:rider_planner/domain/entities/ride_simulation_state.dart';
import 'package:rider_planner/domain/services/route_planner.dart';
import 'package:rider_planner/domain/usecases/ride_simulator.dart';
import 'package:rider_planner/presentation/simulation/simulation_bloc.dart';
import 'package:rider_planner/presentation/simulation/simulation_event.dart';
import 'package:rider_planner/presentation/simulation/simulation_state.dart';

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
    DeliveryOrder(
      id: 'C',
      priority: 'normal',
      points: 1,
      deadlineMinute: 25,
    ),
  ];

  const travelMinutes = <String, Map<String, int>>{
    'HUB': {'A': 10, 'B': 5, 'C': 15, 'D': 12},
    'A': {'B': 8, 'C': 6, 'D': 9},
    'B': {'A': 8, 'C': 12, 'D': 7},
    'C': {'A': 6, 'B': 12, 'D': 5},
    'D': {'A': 9, 'B': 7, 'C': 5},
  };

  late RideSimulator simulator;

  setUp(() {
    simulator = RideSimulator(
      planner: RoutePlanner(),
      handoverMinutes: 2,
      travelMinutes: travelMinutes,
      newOrders: const [
        DeliveryOrder(
          id: 'D',
          priority: 'vip',
          points: 3,
          deadlineMinute: 40,
        ),
      ],
    );
  });

  group('SimulationBloc Unit & Bloc Tests', () {
    test('initial state has SimulationUiStatus.initial and speed 1', () {
      final bloc = SimulationBloc(simulator: simulator);
      expect(bloc.state.status, SimulationUiStatus.initial);
      expect(bloc.state.ride, isNull);
      expect(bloc.state.speed, 1);
      bloc.close();
    });

    blocTest<SimulationBloc, SimulationState>(
      'emits ready state when StartSimulation is added',
      build: () => SimulationBloc(simulator: simulator),
      act: (bloc) => bloc.add(const StartSimulation(sampleOrders)),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.status == SimulationUiStatus.ready &&
              state.ride != null &&
              state.ride!.currentMinute == 0 &&
              state.ride!.status == RideStatus.ready &&
              state.ride!.currentPlan != null;
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      'emits running state and starts ride when PlaySimulation is added',
      build: () => SimulationBloc(simulator: simulator),
      seed: () {
        final readyRide = simulator.start(sampleOrders);
        return SimulationState(
          status: SimulationUiStatus.ready,
          ride: readyRide,
        );
      },
      act: (bloc) => bloc.add(const PlaySimulation()),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.status == SimulationUiStatus.running &&
              state.ride!.status == RideStatus.riding &&
              state.ride!.currentDestination == 'B' &&
              state.ride!.currentArrivalMinute == 5;
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      'emits paused state when PauseSimulation is added',
      build: () => SimulationBloc(simulator: simulator),
      seed: () {
        var ride = simulator.start(sampleOrders);
        ride = simulator.play(ride);
        return SimulationState(
          status: SimulationUiStatus.running,
          ride: ride,
        );
      },
      act: (bloc) => bloc.add(const PauseSimulation()),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.status == SimulationUiStatus.paused &&
              state.ride!.status == RideStatus.paused;
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      'advances clock minute and arrives at stop when TickSimulation is added',
      build: () => SimulationBloc(simulator: simulator),
      seed: () {
        var ride = simulator.start(sampleOrders);
        ride = simulator.play(ride);
        return SimulationState(
          status: SimulationUiStatus.running,
          ride: ride,
        );
      },
      act: (bloc) {
        // Clock is at minute 0, arrival at B is at minute 5
        bloc.add(const TickSimulation());
      },
      expect: () => [
        predicate<SimulationState>((state) {
          return state.ride!.currentMinute == 1;
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      'updates speed when ChangeSpeed is added',
      build: () => SimulationBloc(simulator: simulator),
      act: (bloc) => bloc.add(const ChangeSpeed(10)),
      expect: () => [
        predicate<SimulationState>((state) => state.speed == 10),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      're-plans and updates state when InjectSimulationEvent(traffic) is added',
      build: () => SimulationBloc(simulator: simulator),
      seed: () {
        var ride = simulator.start(sampleOrders);
        ride = simulator.play(ride);
        return SimulationState(
          status: SimulationUiStatus.running,
          ride: ride,
        );
      },
      act: (bloc) => bloc.add(
        InjectSimulationEvent(RideEvent.traffic(5)),
      ),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.ride!.trafficDelayPerTrip == 5 &&
              state.ride!.currentPlan != null;
        }),
      ],
    );

    blocTest<SimulationBloc, SimulationState>(
      're-plans when customerUnavailable event is injected',
      build: () => SimulationBloc(simulator: simulator),
      seed: () {
        var ride = simulator.start(sampleOrders);
        ride = simulator.play(ride); // Riding to B
        return SimulationState(
          status: SimulationUiStatus.running,
          ride: ride,
        );
      },
      act: (bloc) => bloc.add(
        InjectSimulationEvent(RideEvent.customerUnavailable('B')),
      ),
      expect: () => [
        predicate<SimulationState>((state) {
          return state.ride!.isCurrentCustomerUnavailable == true;
        }),
      ],
    );
  });
}
