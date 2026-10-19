import '../entities/delivery_order.dart';
import '../entities/ride_event.dart';
import '../entities/ride_simulation_state.dart';
import '../entities/route_plan.dart';
import '../services/route_planner.dart';

class RideSimulator {
  final RoutePlanner planner;
  final int handoverMinutes;
  final Map<String, Map<String, int>> travelMinutes;
  final List<DeliveryOrder> newOrders;

  RideSimulator({
    required this.planner,
    required this.handoverMinutes,
    required this.travelMinutes,
    required this.newOrders,
  });

  RideSimulationState start(List<DeliveryOrder> orders) {
    final initialPlan = planner.planRoute(
      orders: orders,
      travelMinutes: travelMinutes,
      handoverMinutes: handoverMinutes,
      startLocation: 'HUB',
      startMinute: 0,
      trafficDelayPerTrip: 0,
    );

    return RideSimulationState(
      currentMinute: 0,
      currentLocation: 'HUB',
      status: RideStatus.ready,
      remainingOrders: List.unmodifiable(orders),
      results: const [],
      currentPlan: initialPlan,
      trafficDelayPerTrip: 0,
      nextNewOrderIndex: 0,
      currentDestination: null,
      currentArrivalMinute: null,
      handoverEndsAtMinute: null,
      isCurrentCustomerUnavailable: false,
      message: 'Ride ready.',
    );
  }

  RideSimulationState play(RideSimulationState state) {
    if (state.isFinished) return state;

    if (state.status == RideStatus.ready) {
      if (state.remainingOrders.isEmpty) {
        return _copy(
          state,
          status: RideStatus.completed,
          currentPlan: null,
          message: 'No orders to deliver.',
        );
      }

      final plan = state.currentPlan ??
          planner.planRoute(
            orders: state.remainingOrders,
            travelMinutes: travelMinutes,
            handoverMinutes: handoverMinutes,
            startLocation: state.currentLocation,
            startMinute: state.currentMinute,
            trafficDelayPerTrip: state.trafficDelayPerTrip,
          );

      final nextId = plan.routeIds.first;
      final travel = travelMinutes[state.currentLocation]?[nextId];
      if (travel == null) {
        throw StateError(
          'Missing travel time from ${state.currentLocation} to $nextId.',
        );
      }

      final arrival = state.currentMinute + travel + state.trafficDelayPerTrip;

      return _copy(
        state,
        status: RideStatus.riding,
        currentPlan: plan,
        currentDestination: nextId,
        currentArrivalMinute: arrival,
        message: 'Riding to customer $nextId.',
      );
    }

    if (state.status == RideStatus.paused) {
      final resumedStatus = state.handoverEndsAtMinute != null
          ? RideStatus.handingOver
          : RideStatus.riding;

      final resumedMessage = resumedStatus == RideStatus.handingOver
          ? 'Handing over to customer ${state.currentDestination}.'
          : 'Riding to customer ${state.currentDestination}.';

      return _copy(
        state,
        status: resumedStatus,
        message: resumedMessage,
      );
    }

    return state;
  }

  RideSimulationState pause(RideSimulationState state) {
    if (state.status != RideStatus.riding &&
        state.status != RideStatus.handingOver) {
      return state;
    }

    return _copy(state, status: RideStatus.paused, message: 'Ride paused.');
  }

  RideSimulationState tick(RideSimulationState state) {
    if (state.status != RideStatus.riding &&
        state.status != RideStatus.handingOver) {
      return state;
    }

    final nextMinute = state.currentMinute + 1;
    var updated = _copy(state, currentMinute: nextMinute);

    if (updated.status == RideStatus.riding &&
        updated.currentArrivalMinute != null &&
        nextMinute >= updated.currentArrivalMinute!) {
      updated = _arrive(updated);
    }

    if (updated.status == RideStatus.handingOver &&
        updated.handoverEndsAtMinute != null &&
        nextMinute >= updated.handoverEndsAtMinute!) {
      updated = _finishHandover(updated);
    }

    return updated;
  }

  RideSimulationState injectEvent(
    RideSimulationState state,
    RideEvent event,
  ) {
    if (state.isFinished) return state;

    switch (event.type) {
      case RideEventType.traffic:
        if (event.trafficDelayMinutes < 0) {
          throw ArgumentError('Traffic delay cannot be negative.');
        }

        final nextDelay = state.trafficDelayPerTrip + event.trafficDelayMinutes;
        final candidate = _copy(
          state,
          trafficDelayPerTrip: nextDelay,
          message: 'Traffic delay increased by ${event.trafficDelayMinutes} min.',
        );

        return _copy(
          candidate,
          currentPlan: _projectPlan(candidate),
        );

      case RideEventType.customerUnavailable:
        final id = event.orderId;
        if (id == null) return state;

        // If rider is already travelling to this customer, trip cannot change.
        if (state.currentDestination == id &&
            state.status == RideStatus.riding) {
          final candidate = _copy(
            state,
            isCurrentCustomerUnavailable: true,
            message: 'Customer $id unavailable; skipping handover on arrival.',
          );
          return _copy(
            candidate,
            currentPlan: _projectPlan(candidate),
          );
        }

        final exists = state.remainingOrders.any((o) => o.id == id);
        if (!exists) return state;

        final order = state.remainingOrders.firstWhere((o) => o.id == id);
        final remaining =
            state.remainingOrders.where((o) => o.id != id).toList();

        final candidate = _copy(
          state,
          remainingOrders: remaining,
          results: [
            ...state.results,
            StopResult(
              order: order,
              status: StopStatus.skipped,
              arrivalMinute: state.currentMinute,
            ),
          ],
          message: 'Customer $id marked unavailable (skipped).',
        );

        if (remaining.isEmpty && state.currentDestination == null) {
          return _copy(
            candidate,
            status: RideStatus.completed,
            currentPlan: null,
            message: 'All orders processed.',
          );
        }

        return _copy(
          candidate,
          currentPlan: _projectPlan(candidate),
        );

      case RideEventType.newOrder:
        if (state.nextNewOrderIndex >= newOrders.length) {
          return _copy(state, message: 'No more new orders available.');
        }

        final order = newOrders[state.nextNewOrderIndex];
        final alreadyExists =
            state.remainingOrders.any((o) => o.id == order.id) ||
                state.results.any((r) => r.order.id == order.id);

        if (alreadyExists) {
          return _copy(
            state,
            nextNewOrderIndex: state.nextNewOrderIndex + 1,
            message: 'Order ${order.id} is already in the ride.',
          );
        }

        final candidate = _copy(
          state,
          remainingOrders: [...state.remainingOrders, order],
          nextNewOrderIndex: state.nextNewOrderIndex + 1,
          message: 'New order ${order.id} added.',
        );

        return _copy(
          candidate,
          currentPlan: _projectPlan(candidate),
        );
    }
  }

  RideSimulationState _arrive(RideSimulationState state) {
    final id = state.currentDestination!;
    final order = state.remainingOrders.firstWhere(
      (o) => o.id == id,
      orElse: () => DeliveryOrder(
        id: id,
        priority: 'normal',
        points: 1,
        deadlineMinute: 999,
      ),
    );

    if (state.isCurrentCustomerUnavailable) {
      // Arrived, but customer unavailable: skip 2-min handover entirely.
      final updated = _copy(
        state,
        currentLocation: id,
        status: RideStatus.ready,
        remainingOrders:
            state.remainingOrders.where((o) => o.id != id).toList(),
        results: [
          ...state.results,
          StopResult(
            order: order,
            status: StopStatus.skipped,
            arrivalMinute: state.currentMinute,
          ),
        ],
        currentDestination: null,
        currentArrivalMinute: null,
        handoverEndsAtMinute: null,
        isCurrentCustomerUnavailable: false,
        message: 'Arrived at $id; customer unavailable. Handover skipped.',
      );

      return _startNextTrip(updated);
    }

    final onTime = state.currentMinute <= order.deadlineMinute;

    final candidate = _copy(
      state,
      currentLocation: id,
      status: RideStatus.handingOver,
      handoverEndsAtMinute: state.currentMinute + handoverMinutes,
      results: [
        ...state.results,
        StopResult(
          order: order,
          status: onTime ? StopStatus.onTime : StopStatus.late,
          arrivalMinute: state.currentMinute,
        ),
      ],
      message: 'Handing over to customer $id.',
    );

    return _copy(candidate, currentPlan: _projectPlan(candidate));
  }

  RideSimulationState _finishHandover(RideSimulationState state) {
    final destination = state.currentDestination!;

    final updated = _copy(
      state,
      currentLocation: destination,
      status: RideStatus.ready,
      remainingOrders:
          state.remainingOrders.where((o) => o.id != destination).toList(),
      currentDestination: null,
      currentArrivalMinute: null,
      handoverEndsAtMinute: null,
      message: 'Handover complete at $destination.',
    );

    return _startNextTrip(updated);
  }

  RideSimulationState _startNextTrip(RideSimulationState state) {
    if (state.remainingOrders.isEmpty) {
      return _copy(
        state,
        status: RideStatus.completed,
        currentPlan: null,
        currentDestination: null,
        currentArrivalMinute: null,
        handoverEndsAtMinute: null,
        message: 'All deliveries completed.',
      );
    }

    final plan = planner.planRoute(
      orders: state.remainingOrders,
      travelMinutes: travelMinutes,
      handoverMinutes: handoverMinutes,
      startLocation: state.currentLocation,
      startMinute: state.currentMinute,
      trafficDelayPerTrip: state.trafficDelayPerTrip,
    );

    final nextId = plan.routeIds.first;
    final travel = travelMinutes[state.currentLocation]?[nextId];

    if (travel == null) {
      throw StateError(
        'Missing travel time from ${state.currentLocation} to $nextId.',
      );
    }

    final arrival =
        state.currentMinute + travel + state.trafficDelayPerTrip;

    return _copy(
      state,
      status: RideStatus.riding,
      currentPlan: plan,
      currentDestination: nextId,
      currentArrivalMinute: arrival,
      message: 'Riding to customer $nextId.',
    );
  }

  RoutePlan? _projectPlan(RideSimulationState state) {
    if (state.isFinished || state.remainingOrders.isEmpty) {
      return null;
    }

    if (state.currentDestination == null || state.status == RideStatus.ready) {
      return planner.planRoute(
        orders: state.remainingOrders,
        travelMinutes: travelMinutes,
        handoverMinutes: handoverMinutes,
        startLocation: state.currentLocation,
        startMinute: state.currentMinute,
        trafficDelayPerTrip: state.trafficDelayPerTrip,
      );
    }

    final curId = state.currentDestination!;
    final currentOrder = state.remainingOrders.firstWhere(
      (o) => o.id == curId,
      orElse: () => DeliveryOrder(
        id: curId,
        priority: 'normal',
        points: 1,
        deadlineMinute: 999,
      ),
    );

    int arrivalMinute;
    int leaveMinute;
    bool isOnTime;
    int earnedPoints;
    final isSkipped = state.isCurrentCustomerUnavailable;

    if (state.status == RideStatus.riding) {
      arrivalMinute = state.currentArrivalMinute ?? state.currentMinute;
      leaveMinute =
          isSkipped ? arrivalMinute : arrivalMinute + handoverMinutes;
      isOnTime = !isSkipped && (arrivalMinute <= currentOrder.deadlineMinute);
      earnedPoints = isOnTime ? currentOrder.points : 0;
    } else {
      // Handing over
      arrivalMinute = state.results
              .where((r) => r.order.id == curId)
              .lastOrNull
              ?.arrivalMinute ??
          state.currentMinute;
      leaveMinute = state.handoverEndsAtMinute ?? state.currentMinute;
      isOnTime = arrivalMinute <= currentOrder.deadlineMinute;
      earnedPoints = isOnTime ? currentOrder.points : 0;
    }

    final currentStop = PlannedStop(
      orderId: curId,
      arrivalMinute: arrivalMinute,
      leaveMinute: leaveMinute,
      isOnTime: isOnTime,
      earnedPoints: earnedPoints,
      isSkipped: isSkipped,
    );

    final futureOrders =
        state.remainingOrders.where((o) => o.id != curId).toList();

    if (futureOrders.isEmpty) {
      return RoutePlan(
        stops: [currentStop],
        totalScore: earnedPoints,
        finishMinute: leaveMinute,
      );
    }

    final futurePlan = planner.planRoute(
      orders: futureOrders,
      travelMinutes: travelMinutes,
      handoverMinutes: handoverMinutes,
      startLocation: curId,
      startMinute: leaveMinute,
      trafficDelayPerTrip: state.trafficDelayPerTrip,
    );

    return RoutePlan(
      stops: [currentStop, ...futurePlan.stops],
      totalScore: earnedPoints + futurePlan.totalScore,
      finishMinute: futurePlan.finishMinute,
    );
  }

  RideSimulationState _copy(
    RideSimulationState state, {
    int? currentMinute,
    String? currentLocation,
    RideStatus? status,
    List<DeliveryOrder>? remainingOrders,
    List<StopResult>? results,
    RoutePlan? currentPlan,
    int? trafficDelayPerTrip,
    int? nextNewOrderIndex,
    String? currentDestination,
    int? currentArrivalMinute,
    int? handoverEndsAtMinute,
    bool? isCurrentCustomerUnavailable,
    String? message,
  }) {
    return RideSimulationState(
      currentMinute: currentMinute ?? state.currentMinute,
      currentLocation: currentLocation ?? state.currentLocation,
      status: status ?? state.status,
      remainingOrders:
          List.unmodifiable(remainingOrders ?? state.remainingOrders),
      results: List.unmodifiable(results ?? state.results),
      currentPlan: currentPlan ?? state.currentPlan,
      trafficDelayPerTrip:
          trafficDelayPerTrip ?? state.trafficDelayPerTrip,
      nextNewOrderIndex: nextNewOrderIndex ?? state.nextNewOrderIndex,
      currentDestination: currentDestination ?? state.currentDestination,
      currentArrivalMinute:
          currentArrivalMinute ?? state.currentArrivalMinute,
      handoverEndsAtMinute:
          handoverEndsAtMinute ?? state.handoverEndsAtMinute,
      isCurrentCustomerUnavailable:
          isCurrentCustomerUnavailable ?? state.isCurrentCustomerUnavailable,
      message: message ?? state.message,
    );
  }
}
