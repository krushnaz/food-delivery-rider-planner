import 'package:equatable/equatable.dart';

import '../../domain/entities/ride_simulation_state.dart';

enum SimulationUiStatus {
  initial,
  ready,
  running,
  paused,
  completed,
  failure,
}

class SimulationState extends Equatable {
  final SimulationUiStatus status;
  final RideSimulationState? ride;
  final int speed;
  final String? errorMessage;

  const SimulationState({
    this.status = SimulationUiStatus.initial,
    this.ride,
    this.speed = 1,
    this.errorMessage,
  });

  SimulationState copyWith({
    SimulationUiStatus? status,
    RideSimulationState? ride,
    int? speed,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SimulationState(
      status: status ?? this.status,
      ride: ride ?? this.ride,
      speed: speed ?? this.speed,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, ride, speed, errorMessage];
}
