import '../entities/delivery_order.dart';
import '../entities/route_plan.dart';

class RoutePlanner {
  /// Evaluates all permutations of [orders] and returns the calculated plan for each.
  /// Useful for verifying the worked example and all evaluated routes table.
  List<RoutePlan> evaluateAllRoutes({
    required List<DeliveryOrder> orders,
    required Map<String, Map<String, int>> travelMinutes,
    required int handoverMinutes,
    String startLocation = 'HUB',
    int startMinute = 0,
    int trafficDelayPerTrip = 0,
  }) {
    if (orders.length > 7) {
      throw ArgumentError('Route planning supports at most 7 orders.');
    }
    if (handoverMinutes < 0 || trafficDelayPerTrip < 0) {
      throw ArgumentError('Handover and traffic durations cannot be negative.');
    }

    final ids = orders.map((order) => order.id).toList();
    if (ids.toSet().length != ids.length) {
      throw ArgumentError('Order IDs must be unique.');
    }

    if (orders.isEmpty) {
      return [
        RoutePlan(
          stops: const [],
          totalScore: 0,
          finishMinute: startMinute,
        ),
      ];
    }

    final plans = <RoutePlan>[];

    void evaluate(List<DeliveryOrder> route) {
      var location = startLocation;
      var minute = startMinute;
      var score = 0;
      final stops = <PlannedStop>[];

      for (final order in route) {
        final travel = travelMinutes[location]?[order.id];
        if (travel == null) {
          throw StateError(
            'Missing travel time from $location to ${order.id}.',
          );
        }

        final arrival = minute + travel + trafficDelayPerTrip;
        final onTime = arrival <= order.deadlineMinute;

        stops.add(
          PlannedStop(
            orderId: order.id,
            arrivalMinute: arrival,
            leaveMinute: arrival + handoverMinutes,
            isOnTime: onTime,
            earnedPoints: onTime ? order.points : 0,
          ),
        );

        if (onTime) score += order.points;

        minute = arrival + handoverMinutes;
        location = order.id;
      }

      plans.add(
        RoutePlan(
          stops: List.unmodifiable(stops),
          totalScore: score,
          finishMinute: minute,
        ),
      );
    }

    void permute(List<DeliveryOrder> remaining, List<DeliveryOrder> route) {
      if (remaining.isEmpty) {
        evaluate(route);
        return;
      }

      for (var i = 0; i < remaining.length; i++) {
        final nextRemaining = List<DeliveryOrder>.from(remaining)..removeAt(i);
        permute(nextRemaining, [...route, remaining[i]]);
      }
    }

    permute(orders, []);
    return plans;
  }

  /// Calculates the single best route using the assignment rules and tie-breaking:
  /// a. Highest total score.
  /// b. Earlier finish time (the minute the rider leaves the last stop).
  /// c. Compare the routes as lists of order IDs, alphabetically.
  RoutePlan planRoute({
    required List<DeliveryOrder> orders,
    required Map<String, Map<String, int>> travelMinutes,
    required int handoverMinutes,
    String startLocation = 'HUB',
    int startMinute = 0,
    int trafficDelayPerTrip = 0,
  }) {
    final allRoutes = evaluateAllRoutes(
      orders: orders,
      travelMinutes: travelMinutes,
      handoverMinutes: handoverMinutes,
      startLocation: startLocation,
      startMinute: startMinute,
      trafficDelayPerTrip: trafficDelayPerTrip,
    );

    RoutePlan? bestPlan;
    for (final candidate in allRoutes) {
      if (_isBetter(candidate, bestPlan)) {
        bestPlan = candidate;
      }
    }

    return bestPlan ??
        RoutePlan(
          stops: const [],
          totalScore: 0,
          finishMinute: startMinute,
        );
  }

  /// Alias for [planRoute] for flexibility across use cases.
  RoutePlan plan({
    required List<DeliveryOrder> orders,
    required Map<String, Map<String, int>> travelMinutes,
    required int handoverMinutes,
    String startLocation = 'HUB',
    int startMinute = 0,
    int trafficDelayPerTrip = 0,
  }) {
    return planRoute(
      orders: orders,
      travelMinutes: travelMinutes,
      handoverMinutes: handoverMinutes,
      startLocation: startLocation,
      startMinute: startMinute,
      trafficDelayPerTrip: trafficDelayPerTrip,
    );
  }

  bool _isBetter(RoutePlan candidate, RoutePlan? current) {
    if (current == null) return true;

    // Rule 9a: Highest total score
    if (candidate.totalScore != current.totalScore) {
      return candidate.totalScore > current.totalScore;
    }

    // Rule 9b: Earlier finish time (the minute the rider leaves the last stop)
    if (candidate.finishMinute != current.finishMinute) {
      return candidate.finishMinute < current.finishMinute;
    }

    // Rule 9c: Compare the routes as lists of order IDs, alphabetically
    final cIds = candidate.routeIds;
    final curIds = current.routeIds;
    for (var i = 0; i < cIds.length && i < curIds.length; i++) {
      final cmp = cIds[i].compareTo(curIds[i]);
      if (cmp != 0) return cmp < 0;
    }
    return cIds.length < curIds.length;
  }
}
