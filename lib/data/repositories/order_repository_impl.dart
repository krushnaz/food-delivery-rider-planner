import '../../domain/entities/planner_data.dart';
import '../../domain/repositories/order_repository.dart';
import '../datasources/order_local_data_source.dart';

class OrderRepositoryImpl implements OrderRepository {
  final OrderLocalDataSource dataSource;

  OrderRepositoryImpl(this.dataSource);

  @override
  Future<PlannerData> loadPlannerData() {
    return dataSource.loadPlannerData();
  }
}
