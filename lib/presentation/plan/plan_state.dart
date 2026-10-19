import 'package:equatable/equatable.dart';

import '../../domain/entities/planner_data.dart';
import '../../domain/entities/route_plan.dart';

enum PlanStatus { initial, loading, loaded, planning, planned, failure }

class PlanState extends Equatable {
  final PlanStatus status;
  final PlannerData? data;
  final RoutePlan? plan;
  final String? errorMessage;

  const PlanState({
    this.status = PlanStatus.initial,
    this.data,
    this.plan,
    this.errorMessage,
  });

  PlanState copyWith({
    PlanStatus? status,
    PlannerData? data,
    RoutePlan? plan,
    String? errorMessage,
  }) {
    return PlanState(
      status: status ?? this.status,
      data: data ?? this.data,
      plan: plan ?? this.plan,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, data, plan, errorMessage];
}
