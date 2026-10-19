import 'package:equatable/equatable.dart';

import 'delivery_order.dart';

class PlannerData extends Equatable {
  final int handoverMinutes;
  final List<DeliveryOrder> orders;
  final List<DeliveryOrder> newOrders;
  final Map<String, Map<String, int>> travelMinutes;

  const PlannerData({
    required this.handoverMinutes,
    required this.orders,
    required this.newOrders,
    required this.travelMinutes,
  });

  int travelTime(String from, String to) {
    final time = travelMinutes[from]?[to];

    if (time == null) {
      throw StateError('Missing travel time from $from to $to.');
    }

    return time;
  }

  factory PlannerData.fromJson(Map<String, dynamic> json) {
    final rawTravel = json['travelMinutes'] as Map<String, dynamic>;

    return PlannerData(
      handoverMinutes: json['handoverMinutes'] as int,
      orders: (json['orders'] as List<dynamic>)
          .map(
            (item) => DeliveryOrder.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          )
          .toList(),
      newOrders: (json['newOrders'] as List<dynamic>?)
              ?.map(
                (item) => DeliveryOrder.fromJson(
                  Map<String, dynamic>.from(item as Map),
                ),
              )
              .toList() ??
          const [],
      travelMinutes: rawTravel.map(
        (from, destinations) => MapEntry(
          from,
          (destinations as Map).map(
            (to, minutes) => MapEntry(to.toString(), minutes as int),
          ),
        ),
      ),
    );
  }

  @override
  List<Object?> get props => [
        handoverMinutes,
        orders,
        newOrders,
        travelMinutes,
      ];
}
