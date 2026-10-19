import '../entities/planner_data.dart';
import '../repositories/order_repository.dart';

class LoadOrders {
  final OrderRepository repository;

  LoadOrders(this.repository);

  Future<PlannerData> call() {
    return repository.loadPlannerData();
  }
}
