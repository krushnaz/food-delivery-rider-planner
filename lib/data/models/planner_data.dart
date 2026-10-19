import '../../domain/entities/planner_data.dart';

class PlannerDataModel extends PlannerData {
  const PlannerDataModel({
    required super.handoverMinutes,
    required super.orders,
    required super.newOrders,
    required super.travelMinutes,
  });

  factory PlannerDataModel.fromJson(Map<String, dynamic> json) {
    final domain = PlannerData.fromJson(json);
    return PlannerDataModel(
      handoverMinutes: domain.handoverMinutes,
      orders: domain.orders,
      newOrders: domain.newOrders,
      travelMinutes: domain.travelMinutes,
    );
  }
}
