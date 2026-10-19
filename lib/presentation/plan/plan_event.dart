
import 'package:equatable/equatable.dart';

abstract class PlanEvent extends Equatable {
  const PlanEvent();

  @override
  List<Object?> get props => [];
}

class LoadPlannerData extends PlanEvent {
  const LoadPlannerData();
}

class CalculateRoute extends PlanEvent {
  const CalculateRoute();
}
