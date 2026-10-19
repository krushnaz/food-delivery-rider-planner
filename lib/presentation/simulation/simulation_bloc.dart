import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/ride_simulation_state.dart';
import '../../domain/usecases/ride_simulator.dart';
import 'simulation_event.dart';
import 'simulation_state.dart';

class SimulationBloc extends Bloc<SimulationEvent, SimulationState> {
  final RideSimulator simulator;
  Timer? _ticker;

  SimulationBloc({
    required this.simulator,
  }) : super(const SimulationState()) {
    on<StartSimulation>(_onStart);
    on<PlaySimulation>(_onPlay);
    on<PauseSimulation>(_onPause);
    on<TickSimulation>(_onTick);
    on<ChangeSpeed>(_onChangeSpeed);
    on<InjectSimulationEvent>(_onInjectEvent);
  }

  void _onStart(
    StartSimulation event,
    Emitter<SimulationState> emit,
  ) {
    _ticker?.cancel();
    try {
      final ride = simulator.start(event.orders);

      emit(
        SimulationState(
          status: _mapStatus(ride.status),
          ride: ride,
          speed: state.speed,
        ),
      );
    } catch (error) {
      emit(
        SimulationState(
          status: SimulationUiStatus.failure,
          errorMessage: 'Unable to start simulation: $error',
          speed: state.speed,
        ),
      );
    }
  }

  void _onPlay(
    PlaySimulation event,
    Emitter<SimulationState> emit,
  ) {
    final ride = state.ride;
    if (ride == null || ride.isFinished) return;

    try {
      final updatedRide = simulator.play(ride);
      emit(
        state.copyWith(
          status: _mapStatus(updatedRide.status),
          ride: updatedRide,
          clearError: true,
        ),
      );

      _startTicker(state.speed);
    } catch (error) {
      emit(
        state.copyWith(
          status: SimulationUiStatus.failure,
          errorMessage: 'Unable to resume simulation: $error',
        ),
      );
    }
  }

  void _onPause(
    PauseSimulation event,
    Emitter<SimulationState> emit,
  ) {
    _ticker?.cancel();
    final ride = state.ride;
    if (ride == null || ride.isFinished) return;

    try {
      final updatedRide = simulator.pause(ride);
      emit(
        state.copyWith(
          status: _mapStatus(updatedRide.status),
          ride: updatedRide,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: SimulationUiStatus.failure,
          errorMessage: 'Unable to pause simulation: $error',
        ),
      );
    }
  }

  void _onTick(
    TickSimulation event,
    Emitter<SimulationState> emit,
  ) {
    final ride = state.ride;
    if (ride == null || ride.isFinished) {
      _ticker?.cancel();
      return;
    }

    try {
      final updatedRide = simulator.tick(ride);
      final uiStatus = _mapStatus(updatedRide.status);

      emit(
        state.copyWith(
          status: uiStatus,
          ride: updatedRide,
          clearError: true,
        ),
      );

      if (updatedRide.isFinished) {
        _ticker?.cancel();
      }
    } catch (error) {
      _ticker?.cancel();
      emit(
        state.copyWith(
          status: SimulationUiStatus.failure,
          errorMessage: 'Unable to advance simulation: $error',
        ),
      );
    }
  }

  void _onChangeSpeed(
    ChangeSpeed event,
    Emitter<SimulationState> emit,
  ) {
    if (event.speed <= 0) return;

    final wasRunning = _ticker != null && _ticker!.isActive;
    emit(state.copyWith(speed: event.speed));

    if (wasRunning && state.status == SimulationUiStatus.running) {
      _startTicker(event.speed);
    }
  }

  void _onInjectEvent(
    InjectSimulationEvent event,
    Emitter<SimulationState> emit,
  ) {
    final ride = state.ride;
    if (ride == null || ride.isFinished) return;

    try {
      final updatedRide = simulator.injectEvent(ride, event.event);
      emit(
        state.copyWith(
          status: _mapStatus(updatedRide.status),
          ride: updatedRide,
          clearError: true,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: SimulationUiStatus.failure,
          errorMessage: 'Unable to apply ride event: $error',
        ),
      );
    }
  }

  void _startTicker(int speed) {
    _ticker?.cancel();
    final intervalMs = (1000 / speed).round().clamp(50, 1000);
    _ticker = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      add(const TickSimulation());
    });
  }

  SimulationUiStatus _mapStatus(RideStatus status) {
    switch (status) {
      case RideStatus.ready:
        return SimulationUiStatus.ready;
      case RideStatus.riding:
      case RideStatus.handingOver:
        return SimulationUiStatus.running;
      case RideStatus.paused:
        return SimulationUiStatus.paused;
      case RideStatus.completed:
        return SimulationUiStatus.completed;
    }
  }

  @override
  Future<void> close() {
    _ticker?.cancel();
    return super.close();
  }
}
