import 'package:flutter_test/flutter_test.dart';
import 'package:rider_planner/domain/entities/delivery_order.dart';
import 'package:rider_planner/domain/entities/ride_event.dart';
import 'package:rider_planner/domain/entities/ride_simulation_state.dart';
import 'package:rider_planner/domain/services/route_planner.dart';
import 'package:rider_planner/domain/usecases/ride_simulator.dart';

void main() {
  late RoutePlanner planner;

  // The assignment worked example orders
  const orders = [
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

  // The assignment worked example travel times
  const travelMinutes = <String, Map<String, int>>{
    'HUB': {'A': 10, 'B': 5, 'C': 15, 'D': 12},
    'A': {'B': 8, 'C': 6, 'D': 9},
    'B': {'A': 8, 'C': 12, 'D': 7},
    'C': {'A': 6, 'B': 12, 'D': 5},
    'D': {'A': 9, 'B': 7, 'C': 5},
  };

  setUp(() {
    planner = RoutePlanner();
  });

  group('Domain Requirement Tests (Candidate Brief 8 Required Cases)', () {
    // -------------------------------------------------------------------------
    // 1. Worked example gives B -> A -> C with score 5 AND reproduces all 6 routes
    // -------------------------------------------------------------------------
    test('1. worked example chooses B -> A -> C (score 5) and reproduces all 6 routes', () {
      final allRoutes = planner.evaluateAllRoutes(
        orders: orders,
        travelMinutes: travelMinutes,
        handoverMinutes: 2,
      );

      expect(allRoutes.length, 6);

      // Reproduce each route from the brief table:
      // A->B->C: A 10 (on time), B 20 (late), C 34 (late), score 1
      final abc = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'A->B->C');
      expect(abc.stops[0].arrivalMinute, 10);
      expect(abc.stops[0].isOnTime, isTrue);
      expect(abc.stops[1].arrivalMinute, 20);
      expect(abc.stops[1].isOnTime, isFalse);
      expect(abc.stops[2].arrivalMinute, 34);
      expect(abc.stops[2].isOnTime, isFalse);
      expect(abc.totalScore, 1);

      // A->C->B: A 10 (on time), C 18 (on time), B 32 (late), score 2
      final acb = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'A->C->B');
      expect(acb.stops[0].arrivalMinute, 10);
      expect(acb.stops[0].isOnTime, isTrue);
      expect(acb.stops[1].arrivalMinute, 18);
      expect(acb.stops[1].isOnTime, isTrue);
      expect(acb.stops[2].arrivalMinute, 32);
      expect(acb.stops[2].isOnTime, isFalse);
      expect(acb.totalScore, 2);

      // B->A->C: B 5 (on time), A 15 (on time), C 23 (on time), score 5
      final bac = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'B->A->C');
      expect(bac.stops[0].arrivalMinute, 5);
      expect(bac.stops[0].isOnTime, isTrue);
      expect(bac.stops[1].arrivalMinute, 15);
      expect(bac.stops[1].isOnTime, isTrue);
      expect(bac.stops[2].arrivalMinute, 23);
      expect(bac.stops[2].isOnTime, isTrue);
      expect(bac.totalScore, 5);

      // B->C->A: B 5 (on time), C 19 (on time), A 27 (late), score 4
      final bca = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'B->C->A');
      expect(bca.stops[0].arrivalMinute, 5);
      expect(bca.stops[0].isOnTime, isTrue);
      expect(bca.stops[1].arrivalMinute, 19);
      expect(bca.stops[1].isOnTime, isTrue);
      expect(bca.stops[2].arrivalMinute, 27);
      expect(bca.stops[2].isOnTime, isFalse);
      expect(bca.totalScore, 4);

      // C->A->B: C 15 (on time), A 23 (late), B 33 (late), score 1
      final cab = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'C->A->B');
      expect(cab.stops[0].arrivalMinute, 15);
      expect(cab.stops[0].isOnTime, isTrue);
      expect(cab.stops[1].arrivalMinute, 23);
      expect(cab.stops[1].isOnTime, isFalse);
      expect(cab.stops[2].arrivalMinute, 33);
      expect(cab.stops[2].isOnTime, isFalse);
      expect(cab.totalScore, 1);

      // C->B->A: C 15 (on time), B 29 (late), A 39 (late), score 1
      final cba = allRoutes.firstWhere((r) => r.routeIds.join('->') == 'C->B->A');
      expect(cba.stops[0].arrivalMinute, 15);
      expect(cba.stops[0].isOnTime, isTrue);
      expect(cba.stops[1].arrivalMinute, 29);
      expect(cba.stops[1].isOnTime, isFalse);
      expect(cba.stops[2].arrivalMinute, 39);
      expect(cba.stops[2].isOnTime, isFalse);
      expect(cba.totalScore, 1);

      // Best plan chosen
      final bestPlan = planner.planRoute(
        orders: orders,
        travelMinutes: travelMinutes,
        handoverMinutes: 2,
      );

      expect(bestPlan.routeIds, ['B', 'A', 'C']);
      expect(bestPlan.totalScore, 5);
      expect(bestPlan.finishMinute, 25);
    });

    // -------------------------------------------------------------------------
    // 2. Arrival exactly at the deadline counts as on time
    // -------------------------------------------------------------------------
    test('2. arrival exactly at deadline counts as on time and minute later is late', () {
      const onTimeOrder = DeliveryOrder(
        id: 'A',
        priority: 'normal',
        points: 1,
        deadlineMinute: 10,
      );

      final planOnTime = planner.planRoute(
        orders: [onTimeOrder],
        travelMinutes: const {
          'HUB': {'A': 10},
        },
        handoverMinutes: 2,
      );

      expect(planOnTime.stops.single.arrivalMinute, 10);
      expect(planOnTime.stops.single.isOnTime, isTrue);
      expect(planOnTime.totalScore, 1);

      const lateOrder = DeliveryOrder(
        id: 'A',
        priority: 'normal',
        points: 1,
        deadlineMinute: 9,
      );

      final planLate = planner.planRoute(
        orders: [lateOrder],
        travelMinutes: const {
          'HUB': {'A': 10},
        },
        handoverMinutes: 2,
      );

      expect(planLate.stops.single.arrivalMinute, 10);
      expect(planLate.stops.single.isOnTime, isFalse);
      expect(planLate.totalScore, 0);
    });

    // -------------------------------------------------------------------------
    // 3. The tie rule (score, then finish time, then alphabetical)
    // -------------------------------------------------------------------------
    test('3. tie rule applies score first, then earlier finish time, then alphabetical', () {
      // 3a. Same score, different finish time -> earlier finish time wins
      const orderX = DeliveryOrder(
        id: 'X',
        priority: 'normal',
        points: 1,
        deadlineMinute: 50,
      );
      const orderY = DeliveryOrder(
        id: 'Y',
        priority: 'normal',
        points: 1,
        deadlineMinute: 50,
      );

      // Route X->Y: HUB->X (5), leave 7, X->Y (10), arr 17, finish 19
      // Route Y->X: HUB->Y (10), leave 12, Y->X (15), arr 27, finish 29
      final planEarlierFinish = planner.planRoute(
        orders: [orderX, orderY],
        travelMinutes: const {
          'HUB': {'X': 5, 'Y': 10},
          'X': {'Y': 10},
          'Y': {'X': 15},
        },
        handoverMinutes: 2,
      );

      expect(planEarlierFinish.routeIds, ['X', 'Y']);

      // 3b. Same score, same finish time -> alphabetical order wins
      const orderA = DeliveryOrder(
        id: 'A',
        priority: 'normal',
        points: 1,
        deadlineMinute: 50,
      );
      const orderB = DeliveryOrder(
        id: 'B',
        priority: 'normal',
        points: 1,
        deadlineMinute: 50,
      );

      // Symmetrical travel times: HUB->A=5, HUB->B=5, A<->B=5.
      // Both A->B and B->A score 2 and finish at 14.
      // Alphabetical order: [A, B] comes before [B, A].
      final planAlphabetical = planner.planRoute(
        orders: [orderB, orderA],
        travelMinutes: const {
          'HUB': {'A': 5, 'B': 5},
          'A': {'B': 5},
          'B': {'A': 5},
        },
        handoverMinutes: 2,
      );

      expect(planAlphabetical.routeIds, ['A', 'B']);
    });

    // -------------------------------------------------------------------------
    // 4. Traffic jam re-plan from current stop and time (the +4 example)
    // -------------------------------------------------------------------------
    test('4. traffic jam +4 example re-plans from B at minute 7 and chooses A -> C', () {
      // Worked example on Page 3:
      // Orders left: A (deadline 20), C (deadline 25)
      // Rider leaves B at minute 7.
      // Traffic delay +4 min.
      // A->C: reach A at 7 + 8 + 4 = 19 (on time), leave 21, reach C at 21 + 6 + 4 = 31 (late), score 1, finish 33
      // C->A: reach C at 7 + 12 + 4 = 23 (on time), leave 25, reach A at 25 + 6 + 4 = 35 (late), score 1, finish 37
      // Both score 1, tie rule picks earlier finish: A->C.
      final remainingOrders = [
        orders.firstWhere((o) => o.id == 'A'),
        orders.firstWhere((o) => o.id == 'C'),
      ];

      final plan = planner.planRoute(
        orders: remainingOrders,
        travelMinutes: travelMinutes,
        handoverMinutes: 2,
        startLocation: 'B',
        startMinute: 7,
        trafficDelayPerTrip: 4,
      );

      expect(plan.routeIds, ['A', 'C']);
      expect(plan.totalScore, 1);
      expect(plan.stops[0].arrivalMinute, 19);
      expect(plan.stops[0].leaveMinute, 21);
      expect(plan.stops[0].isOnTime, isTrue);
      expect(plan.stops[1].arrivalMinute, 31);
      expect(plan.stops[1].isOnTime, isFalse);
      expect(plan.finishMinute, 33);
    });

    // -------------------------------------------------------------------------
    // 5. Customer not available (including "already travelling to it")
    // -------------------------------------------------------------------------
    test('5. customer not available while already travelling skips handover and replans', () {
      // Worked example on Page 3:
      // Rider rides to A (leaves B at 7, arrives 15).
      // "A not available" pressed at minute 10.
      // Rider reaches A at 15. No handover, A marked skipped (0 pts).
      // Re-plans from A at 15: reaches C at 15 + 6 = 21 (deadline 25, on time).
      // Final ride: B on time (3), C on time (1), A skipped. Total score 4.
      final simulator = RideSimulator(
        planner: planner,
        handoverMinutes: 2,
        travelMinutes: travelMinutes,
        newOrders: const [],
      );

      var state = simulator.start(orders);
      state = simulator.play(state); // rides to B (arr 5, lv 7)

      // Advance to minute 7 (B delivered, leaving for A)
      for (var m = 0; m < 7; m++) {
        state = simulator.tick(state);
      }
      expect(state.currentLocation, 'B');
      expect(state.currentDestination, 'A');
      expect(state.currentArrivalMinute, 15);

      // Advance to minute 10 while riding to A
      for (var m = 7; m < 10; m++) {
        state = simulator.tick(state);
      }
      expect(state.currentMinute, 10);

      // Inject "A unavailable" at minute 10
      state = simulator.injectEvent(state, RideEvent.customerUnavailable('A'));
      expect(state.isCurrentCustomerUnavailable, isTrue);
      // Mid-ride plan projected: A skipped at 15, C arrives at 21 on time
      expect(state.currentPlan?.routeIds, ['A', 'C']);
      expect(state.currentPlan?.stops[1].arrivalMinute, 21);

      // Advance to minute 15 (arrival at A)
      for (var m = 10; m < 15; m++) {
        state = simulator.tick(state);
      }

      // At minute 15: arrival at A, handover is skipped, order A marked skipped
      expect(state.currentMinute, 15);
      expect(state.currentLocation, 'A');
      final aResult = state.results.firstWhere((r) => r.order.id == 'A');
      expect(aResult.status, StopStatus.skipped);

      // Immediately en route to C at minute 15, arriving at 21
      expect(state.currentDestination, 'C');
      expect(state.currentArrivalMinute, 21);

      // Advance to end of ride
      while (!state.isFinished) {
        state = simulator.tick(state);
      }

      expect(state.currentMinute, 23); // C arrives at 21, leaves at 23
      expect(state.totalScore, 4); // B (3) + C (1) = 4
      expect(state.onTimeCount, 2);
      expect(state.skippedCount, 1);
    });

    // -------------------------------------------------------------------------
    // 6. New order added mid-ride
    // -------------------------------------------------------------------------
    test('6. new order added mid-ride plans remaining orders and achieves max score', () {
      // Worked example on Page 4:
      // Order D (VIP, 3 pts, deadline 40) is added when rider leaves B at minute 7.
      // Best order from B at 7 is A -> C -> D:
      // A arr 15 lv 17, C arr 23 lv 25, D arr 30 lv 32.
      // Total score: B(3) + A(1) + C(1) + D(3) = 8.
      const orderD = DeliveryOrder(
        id: 'D',
        priority: 'vip',
        points: 3,
        deadlineMinute: 40,
      );

      final simulator = RideSimulator(
        planner: planner,
        handoverMinutes: 2,
        travelMinutes: travelMinutes,
        newOrders: const [orderD],
      );

      var state = simulator.start(orders);
      state = simulator.play(state);

      // Deliver B and advance to minute 7
      for (var m = 0; m < 7; m++) {
        state = simulator.tick(state);
      }
      expect(state.currentMinute, 7);

      // Inject new order event at minute 7
      state = simulator.injectEvent(state, RideEvent.newOrder());
      expect(state.remainingOrders.any((o) => o.id == 'D'), isTrue);

      // Plan should now include D
      expect(state.currentPlan?.routeIds, contains('D'));

      // Advance to completion
      while (!state.isFinished) {
        state = simulator.tick(state);
      }

      expect(state.totalScore, 8);
      expect(state.onTimeCount, 4); // B, A, C, D all on time
    });

    // -------------------------------------------------------------------------
    // 7. Points are maximised, not the number of on-time orders
    // -------------------------------------------------------------------------
    test('7. planner prioritizes highest total score over order count', () {
      // Suppose two choices:
      // Route 1 delivers 2 normal orders on time = 2 points.
      // Route 2 delivers 1 VIP order on time = 3 points (and normal orders late).
      // The planner must choose Route 2 because 3 points > 2 points.
      const normal1 = DeliveryOrder(
        id: 'N1',
        priority: 'normal',
        points: 1,
        deadlineMinute: 15,
      );
      const normal2 = DeliveryOrder(
        id: 'N2',
        priority: 'normal',
        points: 1,
        deadlineMinute: 20,
      );
      const vipOrder = DeliveryOrder(
        id: 'VIP',
        priority: 'vip',
        points: 3,
        deadlineMinute: 10,
      );

      final testTravel = <String, Map<String, int>>{
        'HUB': {'VIP': 10, 'N1': 5, 'N2': 18},
        'VIP': {'N1': 20, 'N2': 20},
        'N1': {'VIP': 20, 'N2': 5},
        'N2': {'VIP': 20, 'N1': 5},
      };

      final plan = planner.planRoute(
        orders: [normal1, normal2, vipOrder],
        travelMinutes: testTravel,
        handoverMinutes: 2,
      );

      // Going to VIP first scores 3 points (VIP on time). Going to N1 first would get 2 points.
      expect(plan.routeIds.first, 'VIP');
      expect(plan.totalScore, 3);
    });

    // -------------------------------------------------------------------------
    // 8. Re-planning does not restart from the HUB
    // -------------------------------------------------------------------------
    test('8. re-planning uses current location and current minute without restarting from HUB', () {
      final subOrders = [
        orders.firstWhere((o) => o.id == 'A'),
        orders.firstWhere((o) => o.id == 'C'),
      ];

      final planFromB = planner.planRoute(
        orders: subOrders,
        travelMinutes: travelMinutes,
        handoverMinutes: 2,
        startLocation: 'B',
        startMinute: 7,
      );

      // Leg 1 is B -> A (8 min) starting at 7 -> arrives at 15
      expect(planFromB.stops.first.arrivalMinute, 15);
      expect(planFromB.stops.first.leaveMinute, 17);
      // Leg 2 is A -> C (6 min) starting at 17 -> arrives at 23
      expect(planFromB.stops.last.arrivalMinute, 23);
      expect(planFromB.stops.last.leaveMinute, 25);
      expect(planFromB.finishMinute, 25);
    });
  });

  group('Planner Validation & Edge Cases', () {
    test('rejects more than 7 orders', () {
      final tooMany = List.generate(
        8,
        (i) => DeliveryOrder(
          id: 'O$i',
          priority: 'normal',
          points: 1,
          deadlineMinute: 100,
        ),
      );

      expect(
        () => planner.planRoute(
          orders: tooMany,
          travelMinutes: const {},
          handoverMinutes: 2,
        ),
        throwsArgumentError,
      );
    });

    test('handles empty order list', () {
      final plan = planner.planRoute(
        orders: const [],
        travelMinutes: const {},
        handoverMinutes: 2,
      );

      expect(plan.stops, isEmpty);
      expect(plan.totalScore, 0);
      expect(plan.finishMinute, 0);
    });
  });
}
