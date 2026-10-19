import 'package:equatable/equatable.dart';

import 'delivery_order.dart';
import 'route_plan.dart';

enum RideStatus {
  ready,
  riding,
  handingOver,
  paused,
  completed,
}

enum StopStatus {
  pending,
  riding,
  onTime,
  late,
  skipped,
}

class StopResult extends Equatable {
  final DeliveryOrder order;
  final StopStatus status;
  final int? arrivalMinute;

  const StopResult({
    required this.order,
    required this.status,
    this.arrivalMinute,
  });

  StopResult copyWith({
    DeliveryOrder? order,
    StopStatus? status,
    int? arrivalMinute,
    bool clearArrivalMinute = false,
  }) {
    return StopResult(
      order: order ?? this.order,
      status: status ?? this.status,
      arrivalMinute: clearArrivalMinute
          ? null
          : arrivalMinute ?? this.arrivalMinute,
    );
  }

  @override
  List<Object?> get props => [order, status, arrivalMinute];
}

class RideSimulationState extends Equatable {
  final int currentMinute;
  final String currentLocation;
  final RideStatus status;
  final List<DeliveryOrder> remainingOrders;
  final List<StopResult> results;
  final RoutePlan? currentPlan;
  final int trafficDelayPerTrip;
  final int nextNewOrderIndex;
  final String? currentDestination;
  final int? currentArrivalMinute;
  final int? handoverEndsAtMinute;
  final bool isCurrentCustomerUnavailable;
  final String message;

  const RideSimulationState({
    required this.currentMinute,
    required this.currentLocation,
    required this.status,
    required this.remainingOrders,
    required this.results,
    required this.currentPlan,
    required this.trafficDelayPerTrip,
    required this.nextNewOrderIndex,
    required this.currentDestination,
    required this.currentArrivalMinute,
    required this.handoverEndsAtMinute,
    required this.isCurrentCustomerUnavailable,
    required this.message,
  });

  int get totalScore => results.fold(
        0,
        (total, result) =>
            total +
            (result.status == StopStatus.onTime
                ? result.order.points
                : 0),
      );

  int get onTimeCount =>
      results.where((result) => result.status == StopStatus.onTime).length;

  int get lateCount =>
      results.where((result) => result.status == StopStatus.late).length;

  int get skippedCount =>
      results.where((result) => result.status == StopStatus.skipped).length;

  bool get isFinished => status == RideStatus.completed;

  @override
  List<Object?> get props => [
        currentMinute,
        currentLocation,
        status,
        remainingOrders,
        results,
        currentPlan,
        trafficDelayPerTrip,
        nextNewOrderIndex,
        currentDestination,
        currentArrivalMinute,
        handoverEndsAtMinute,
        isCurrentCustomerUnavailable,
        message,
      ];
}
