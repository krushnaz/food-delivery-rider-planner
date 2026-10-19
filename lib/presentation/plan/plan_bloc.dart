import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/services/route_planner.dart';
import '../../domain/usecases/load_orders.dart';
import 'plan_event.dart';
import 'plan_state.dart';

class PlanBloc extends Bloc<PlanEvent, PlanState> {
  final LoadOrders loadOrders;
  final RoutePlanner routePlanner;

  PlanBloc({
    required this.loadOrders,
    required this.routePlanner,
  }) : super(const PlanState()) {
    on<LoadPlannerData>(_onLoad);
    on<CalculateRoute>(_onCalculate);
  }

  Future<void> _onLoad(
    LoadPlannerData event,
    Emitter<PlanState> emit,
  ) async {
    emit(state.copyWith(status: PlanStatus.loading));

    try {
      final data = await loadOrders();
      emit(PlanState(status: PlanStatus.loaded, data: data));
    } catch (error) {
      emit(
        PlanState(
          status: PlanStatus.failure,
          errorMessage: 'Unable to load planner data: $error',
        ),
      );
    }
  }

  void _onCalculate(
    CalculateRoute event,
    Emitter<PlanState> emit,
  ) {
    final data = state.data;

    if (data == null) {
      emit(
        state.copyWith(
          status: PlanStatus.failure,
          errorMessage: 'Load the orders before planning the route.',
        ),
      );
      return;
    }

    emit(state.copyWith(status: PlanStatus.planning));

    try {
      final plan = routePlanner.planRoute(
        orders: data.orders,
        travelMinutes: data.travelMinutes,
        handoverMinutes: data.handoverMinutes,
      );

      emit(
        PlanState(
          status: PlanStatus.planned,
          data: data,
          plan: plan,
        ),
      );
    } catch (error) {
      emit(
        PlanState(
          status: PlanStatus.failure,
          data: data,
          errorMessage: 'Unable to calculate route: $error',
        ),
      );
    }
  }
}
