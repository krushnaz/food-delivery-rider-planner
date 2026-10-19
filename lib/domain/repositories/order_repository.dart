import '../entities/planner_data.dart';

abstract class OrderRepository {
  Future<PlannerData> loadPlannerData();
}
