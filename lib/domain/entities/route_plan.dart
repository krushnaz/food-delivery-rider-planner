import 'package:equatable/equatable.dart';

class PlannedStop extends Equatable {
  final String orderId;
  final int arrivalMinute;
  final int leaveMinute;
  final bool isOnTime;
  final int earnedPoints;
  final bool isSkipped;

  const PlannedStop({
    required this.orderId,
    required this.arrivalMinute,
    required this.leaveMinute,
    required this.isOnTime,
    required this.earnedPoints,
    this.isSkipped = false,
  });

  @override
  List<Object?> get props => [
        orderId,
        arrivalMinute,
        leaveMinute,
        isOnTime,
        earnedPoints,
        isSkipped,
      ];
}

class RoutePlan extends Equatable {
  final List<PlannedStop> stops;
  final int totalScore;
  final int finishMinute;

  const RoutePlan({
    required this.stops,
    required this.totalScore,
    required this.finishMinute,
  });

  List<String> get routeIds => stops.map((stop) => stop.orderId).toList();

  @override
  List<Object?> get props => [stops, totalScore, finishMinute];
}
