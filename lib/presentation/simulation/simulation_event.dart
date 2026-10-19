import 'package:equatable/equatable.dart';

import '../../domain/entities/delivery_order.dart';
import '../../domain/entities/ride_event.dart';

abstract class SimulationEvent extends Equatable {
  const SimulationEvent();

  @override
  List<Object?> get props => [];
}

/// Initializes a ride using the selected delivery orders.
class StartSimulation extends SimulationEvent {
  final List<DeliveryOrder> orders;

  const StartSimulation(this.orders);

  @override
  List<Object?> get props => [orders];
}

/// Starts or resumes the simulated ride.
class PlaySimulation extends SimulationEvent {
  const PlaySimulation();
}

/// Pauses the simulated ride.
class PauseSimulation extends SimulationEvent {
  const PauseSimulation();
}

/// Advances the simulated clock by one minute.
class TickSimulation extends SimulationEvent {
  const TickSimulation();
}

/// Changes the simulation clock speed (e.g. 1x, 5x, 10x).
class ChangeSpeed extends SimulationEvent {
  final int speed;

  const ChangeSpeed(this.speed);

  @override
  List<Object?> get props => [speed];
}

/// Applies a traffic, customer-unavailable, or new-order event.
class InjectSimulationEvent extends SimulationEvent {
  final RideEvent event;

  const InjectSimulationEvent(this.event);

  @override
  List<Object?> get props => [event];
}