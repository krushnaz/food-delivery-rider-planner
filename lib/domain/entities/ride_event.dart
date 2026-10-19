import 'package:equatable/equatable.dart';

enum RideEventType {
  traffic,
  customerUnavailable,
  newOrder,
}

class RideEvent extends Equatable {
  final RideEventType type;
  final int trafficDelayMinutes;
  final String? orderId;

  const RideEvent._({
    required this.type,
    this.trafficDelayMinutes = 0,
    this.orderId,
  });

  factory RideEvent.traffic(int additionalMinutes) {
    if (additionalMinutes < 0) {
      throw ArgumentError.value(
        additionalMinutes,
        'additionalMinutes',
        'Must not be negative.',
      );
    }

    return RideEvent._(
      type: RideEventType.traffic,
      trafficDelayMinutes: additionalMinutes,
    );
  }

  factory RideEvent.customerUnavailable([String? orderId]) {
    return RideEvent._(
      type: RideEventType.customerUnavailable,
      orderId: orderId,
    );
  }

  factory RideEvent.newOrder() {
    return const RideEvent._(type: RideEventType.newOrder);
  }

  @override
  List<Object?> get props => [type, trafficDelayMinutes, orderId];
}
