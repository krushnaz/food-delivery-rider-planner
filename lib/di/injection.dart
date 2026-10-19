import 'package:get_it/get_it.dart';

import '../data/datasources/order_local_data_source.dart';
import '../data/repositories/order_repository_impl.dart';
import '../domain/repositories/order_repository.dart';
import '../domain/services/route_planner.dart';
import '../domain/usecases/load_orders.dart';

final getIt = GetIt.instance;

void configureDependencies() {
  if (getIt.isRegistered<OrderLocalDataSource>()) {
    return;
  }

  getIt.registerLazySingleton<OrderLocalDataSource>(
    OrderLocalDataSource.new,
  );

  getIt.registerLazySingleton<OrderRepository>(
    () => OrderRepositoryImpl(
      getIt<OrderLocalDataSource>(),
    ),
  );

  getIt.registerLazySingleton<LoadOrders>(
    () => LoadOrders(getIt<OrderRepository>()),
  );

  getIt.registerLazySingleton<RoutePlanner>(
    RoutePlanner.new,
  );
}
