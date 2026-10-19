import 'package:equatable/equatable.dart';

class DeliveryOrder extends Equatable {
  final String id;
  final String priority;
  final int points;
  final int deadlineMinute;

  const DeliveryOrder({
    required this.id,
    required this.priority,
    required this.points,
    required this.deadlineMinute,
  });

  bool get isVip => priority.toLowerCase() == 'vip';

  factory DeliveryOrder.fromJson(Map<String, dynamic> json) {
    return DeliveryOrder(
      id: json['id'] as String,
      priority: json['priority'] as String,
      points: json['points'] as int,
      deadlineMinute: json['deadlineMinute'] as int,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'priority': priority,
        'points': points,
        'deadlineMinute': deadlineMinute,
      };

  @override
  List<Object?> get props => [id, priority, points, deadlineMinute];
}
