import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/ride_event.dart';
import '../../domain/entities/ride_simulation_state.dart';
import '../../domain/entities/route_plan.dart';
import 'simulation_bloc.dart';
import 'simulation_event.dart';
import 'simulation_state.dart';

class SimulationScreen extends StatelessWidget {
  const SimulationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocConsumer<SimulationBloc, SimulationState>(
      listenWhen: (previous, current) {
        // Automatically show result summary when ride transitions to finished
        final wasFinished = previous.ride?.isFinished ?? false;
        final isNowFinished = current.ride?.isFinished ?? false;
        return !wasFinished && isNowFinished;
      },
      listener: (context, state) {
        if (state.ride != null && state.ride!.isFinished) {
          _showCompletionModal(context, state.ride!);
        }
      },
      builder: (context, state) {
        final ride = state.ride;

        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Icon(
                  Icons.delivery_dining_rounded,
                  color: isDark
                      ? AppTheme.brandSecondary
                      : AppTheme.brandPrimary,
                  size: 28,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Live Ride Simulation',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ],
            ),
            actions: [
              _SpeedSelector(
                currentSpeed: state.speed,
                onSelected: (speed) {
                  context.read<SimulationBloc>().add(ChangeSpeed(speed));
                },
              ),
            ],
          ),
          bottomNavigationBar: ride != null && !ride.isFinished
              ? _PersistentEventsBar(ride: ride)
              : null,
          body: Builder(
            builder: (context) {
              if (state.status == SimulationUiStatus.initial || ride == null) {
                if (state.status == SimulationUiStatus.failure) {
                  return Center(
                    child: _ErrorCard(
                      state.errorMessage ?? 'Unable to start simulation.',
                    ),
                  );
                }
                return const Center(child: CircularProgressIndicator());
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  // Hero Clock & Live Rider Status Banner
                  _LiveHeroBanner(ride: ride, uiStatus: state.status),
                  const SizedBox(height: 14),

                  // Controls (Play / Pause / Step)
                  _RideControls(ride: ride, uiStatus: state.status),
                  const SizedBox(height: 14),

                  // Route Stepper & Animated Progress Timeline
                  _RouteTimelineStepper(ride: ride),
                  const SizedBox(height: 14),

                  // Active / Projected Plan (Updated after events!)
                  if (ride.currentPlan != null)
                    _ActivePlanCard(plan: ride.currentPlan!),
                  if (ride.currentPlan != null) const SizedBox(height: 14),

                  // Completed Deliveries List
                  _CompletedStopsSection(results: ride.results),

                  // If ride is completed, show summary card inline as well
                  if (ride.isFinished) ...[
                    const SizedBox(height: 16),
                    _RideCompletedCard(
                      ride: ride,
                      onViewSummary: () => _showCompletionModal(context, ride),
                    ),
                  ],

                  if (state.status == SimulationUiStatus.failure &&
                      state.errorMessage != null) ...[
                    const SizedBox(height: 12),
                    _ErrorCard(state.errorMessage!),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  void _showCompletionModal(BuildContext context, RideSimulationState ride) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => _ResultModal(ride: ride),
    );
  }
}

// ---------------------------------------------------------------------------
// 1. Hero Live Ride Banner
// ---------------------------------------------------------------------------
class _LiveHeroBanner extends StatelessWidget {
  final RideSimulationState ride;
  final SimulationUiStatus uiStatus;

  const _LiveHeroBanner({required this.ride, required this.uiStatus});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activityText = _riderActivity(ride);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF991B1B), const Color(0xFF9A3412)]
              : [AppTheme.brandPrimary, AppTheme.brandSecondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brandPrimary.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      uiStatus == SimulationUiStatus.running
                          ? Icons.sensors_rounded
                          : Icons.pause_circle_outline_rounded,
                      size: 13,
                      color: Colors.white,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      uiStatus == SimulationUiStatus.running
                          ? 'SIMULATION LIVE'
                          : 'SIMULATION PAUSED',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              if (ride.trafficDelayPerTrip > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade900.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.traffic_rounded,
                        size: 13,
                        color: Colors.amber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '+${ride.trafficDelayPerTrip}m traffic',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SIMULATED CLOCK',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Text(
                      '${ride.currentMinute} min',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Text(
                      'SCORE EARNED',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '${ride.totalScore} pts',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  ride.status == RideStatus.handingOver
                      ? Icons.handshake_rounded
                      : Icons.motorcycle_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    activityText,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _riderActivity(RideSimulationState ride) {
    if (ride.isFinished) {
      return 'All deliveries processed. Shift completed.';
    }
    if (ride.status == RideStatus.ready) {
      return 'At HUB (minute 0). Ready to depart.';
    }
    if (ride.status == RideStatus.handingOver) {
      final dest = ride.currentDestination ?? ride.currentLocation;
      return 'Handing over order to customer $dest (ends min ${ride.handoverEndsAtMinute}).';
    }
    if (ride.status == RideStatus.riding) {
      final dest = ride.currentDestination ?? '?';
      final eta = ride.currentArrivalMinute ?? '?';
      return 'Riding to customer $dest (ETA: min $eta).';
    }
    return ride.message;
  }
}

// ---------------------------------------------------------------------------
// 2. Ride Controls (Play, Pause, Step) - Driven by BLoC
// ---------------------------------------------------------------------------
class _RideControls extends StatelessWidget {
  final RideSimulationState ride;
  final SimulationUiStatus uiStatus;

  const _RideControls({required this.ride, required this.uiStatus});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final isRunning = uiStatus == SimulationUiStatus.running;
    final isFinished = ride.isFinished;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              onPressed: isFinished
                  ? null
                  : () {
                      if (isRunning) {
                        context.read<SimulationBloc>().add(
                          const PauseSimulation(),
                        );
                      } else {
                        context.read<SimulationBloc>().add(
                          const PlaySimulation(),
                        );
                      }
                    },
              style: FilledButton.styleFrom(
                backgroundColor: isDark
                    ? AppTheme.brandSecondary
                    : AppTheme.brandPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 20,
              ),
              label: Text(
                isRunning ? 'Pause Ride' : 'Play Ride',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(width: 10),
          OutlinedButton.icon(
            onPressed: isFinished || isRunning
                ? null
                : () {
                    context.read<SimulationBloc>().add(const TickSimulation());
                  },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.skip_next_rounded, size: 20),
            label: const Text(
              '+1 min',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. Visual Timeline / Stepper with Smooth Animated Progress
// ---------------------------------------------------------------------------
class _RouteTimelineStepper extends StatelessWidget {
  final RideSimulationState ride;

  const _RouteTimelineStepper({required this.ride});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Collect all order IDs across completed results, current trip, and future plan
    final completedIds = ride.results.map((r) => r.order.id).toList();
    final remainingIds = ride.remainingOrders.map((o) => o.id).toList();

    // Sequence of stops: completed stops first, then remaining stops in planned order
    final orderedStops = <String>[...completedIds];
    if (ride.currentPlan != null) {
      for (final id in ride.currentPlan!.routeIds) {
        if (!orderedStops.contains(id)) {
          orderedStops.add(id);
        }
      }
    }
    for (final id in remainingIds) {
      if (!orderedStops.contains(id)) {
        orderedStops.add(id);
      }
    }

    final totalStops = orderedStops.length;
    final completedCount = ride.results.length;
    final progressFraction = totalStops == 0
        ? 0.0
        : (completedCount / totalStops).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.linear_scale_rounded, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Route Progress & Stops',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Text(
                '${(progressFraction * 100).round()}% complete',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: isDark
                      ? AppTheme.statusOnTimeDark
                      : AppTheme.statusOnTimeLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progressFraction),
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeInOut,
              builder: (context, val, _) => LinearProgressIndicator(
                value: val,
                minHeight: 8,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(
                  isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Horizontal stepper / sequence chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _StepperNode(
                  label: 'HUB',
                  status: _NodeStatus.completed,
                  isHub: true,
                ),
                for (final orderId in orderedStops) ...[
                  Container(
                    width: 18,
                    height: 2,
                    color: theme.colorScheme.outlineVariant,
                  ),
                  _buildStopNode(context, orderId),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopNode(BuildContext context, String orderId) {
    // Check if finished
    final result = ride.results.where((r) => r.order.id == orderId).lastOrNull;

    if (result != null) {
      if (result.status == StopStatus.skipped) {
        return _StepperNode(
          label: orderId,
          status: _NodeStatus.skipped,
          minuteText: result.arrivalMinute != null
              ? '${result.arrivalMinute}m'
              : 'skip',
        );
      }
      if (result.status == StopStatus.onTime) {
        return _StepperNode(
          label: orderId,
          status: _NodeStatus.onTime,
          minuteText: '${result.arrivalMinute}m',
        );
      }
      return _StepperNode(
        label: orderId,
        status: _NodeStatus.late,
        minuteText: '${result.arrivalMinute}m',
      );
    }

    // Check if current stop
    if (ride.currentDestination == orderId) {
      return _StepperNode(
        label: orderId,
        status: _NodeStatus.active,
        minuteText: 'now',
      );
    }

    // Upcoming planned stop
    final planned = ride.currentPlan?.stops
        .where((s) => s.orderId == orderId)
        .firstOrNull;

    return _StepperNode(
      label: orderId,
      status: _NodeStatus.pending,
      minuteText: planned != null ? 'min ${planned.arrivalMinute}' : 'pending',
    );
  }
}

enum _NodeStatus { completed, active, pending, onTime, late, skipped }

class _StepperNode extends StatelessWidget {
  final String label;
  final _NodeStatus status;
  final String? minuteText;
  final bool isHub;

  const _StepperNode({
    required this.label,
    required this.status,
    this.minuteText,
    this.isHub = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case _NodeStatus.completed:
      case _NodeStatus.onTime:
        bg = isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5);
        fg = isDark ? AppTheme.statusOnTimeDark : AppTheme.statusOnTimeLight;
        icon = isHub ? Icons.storefront_rounded : Icons.check_circle_rounded;
      case _NodeStatus.late:
        bg = isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2);
        fg = isDark ? AppTheme.statusLateDark : AppTheme.statusLateLight;
        icon = Icons.warning_rounded;
      case _NodeStatus.skipped:
        bg = isDark ? const Color(0xFF451A03) : const Color(0xFFFEF3C7);
        fg = isDark ? AppTheme.statusSkippedDark : AppTheme.statusSkippedLight;
        icon = Icons.skip_next_rounded;
      case _NodeStatus.active:
        bg = isDark ? const Color(0xFF7C2D12) : const Color(0xFFFFEDD5);
        fg = isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary;
        icon = Icons.navigation_rounded;
      case _NodeStatus.pending:
        bg = theme.colorScheme.surfaceContainerHighest;
        fg = theme.colorScheme.onSurfaceVariant;
        icon = Icons.schedule_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: status == _NodeStatus.active
              ? (isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary)
              : Colors.transparent,
          width: status == _NodeStatus.active ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  color: fg,
                ),
              ),
              if (minuteText != null)
                Text(
                  minuteText!,
                  style: TextStyle(
                    fontSize: 8,
                    fontWeight: FontWeight.w700,
                    color: fg.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. Active / Projected Route Plan (Screen 3: Show updated plan)
// ---------------------------------------------------------------------------
class _ActivePlanCard extends StatelessWidget {
  final RoutePlan plan;

  const _ActivePlanCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark
              ? AppTheme.brandSecondary.withValues(alpha: 0.4)
              : AppTheme.brandPrimary.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.alt_route_rounded,
                color: isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Text(
                'Active Route Plan',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color:
                      (isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary)
                          .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Finish: min ${plan.finishMinute}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isDark
                        ? AppTheme.brandSecondary
                        : AppTheme.brandPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Automatically recalculated when events are applied.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final stop in plan.stops) _PlannedStopChip(stop: stop),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlannedStopChip extends StatelessWidget {
  final PlannedStop stop;

  const _PlannedStopChip({required this.stop});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Color bg;
    Color fg;
    IconData icon;

    if (stop.isSkipped) {
      bg = isDark ? const Color(0xFF451A03) : const Color(0xFFFEF3C7);
      fg = isDark ? AppTheme.statusSkippedDark : AppTheme.statusSkippedLight;
      icon = Icons.skip_next_rounded;
    } else if (stop.isOnTime) {
      bg = isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5);
      fg = isDark ? AppTheme.statusOnTimeDark : AppTheme.statusOnTimeLight;
      icon = Icons.check_circle_rounded;
    } else {
      bg = isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2);
      fg = isDark ? AppTheme.statusLateDark : AppTheme.statusLateLight;
      icon = Icons.warning_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            'Order ${stop.orderId} (min ${stop.arrivalMinute})',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: fg,
            ),
          ),
          if (!stop.isSkipped && stop.earnedPoints > 0) ...[
            const SizedBox(width: 4),
            Text(
              '+${stop.earnedPoints}pt',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Completed Stops Section
// ---------------------------------------------------------------------------
class _CompletedStopsSection extends StatelessWidget {
  final List<StopResult> results;

  const _CompletedStopsSection({required this.results});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.history_rounded, size: 20),
              const SizedBox(width: 8),
              const Text(
                'Completed Deliveries',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
              ),
              const Spacer(),
              Text(
                '${results.length} stops',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (results.isEmpty)
            Container(
              padding: const EdgeInsets.all(16),
              alignment: Alignment.center,
              child: const Text(
                'No deliveries completed yet. Play ride to start.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            )
          else
            for (final r in results) _ResultItemRow(result: r),
        ],
      ),
    );
  }
}

class _ResultItemRow extends StatelessWidget {
  final StopResult result;

  const _ResultItemRow({required this.result});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color color;
    IconData icon;
    String statusLabel;
    int points;

    switch (result.status) {
      case StopStatus.onTime:
        color = isDark ? AppTheme.statusOnTimeDark : AppTheme.statusOnTimeLight;
        icon = Icons.check_circle_rounded;
        statusLabel = 'Delivered on time';
        points = result.order.points;
      case StopStatus.late:
        color = isDark ? AppTheme.statusLateDark : AppTheme.statusLateLight;
        icon = Icons.warning_rounded;
        statusLabel = 'Delivered late (0 pts)';
        points = 0;
      case StopStatus.skipped:
        color = isDark
            ? AppTheme.statusSkippedDark
            : AppTheme.statusSkippedLight;
        icon = Icons.skip_next_rounded;
        statusLabel = 'Customer unavailable (skipped)';
        points = 0;
      default:
        color = theme.colorScheme.outline;
        icon = Icons.pending_rounded;
        statusLabel = 'Pending';
        points = 0;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Customer ${result.order.id}',
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                    if (result.order.isVip) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppTheme.vipBgDark
                              : AppTheme.vipBgLight,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'VIP',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                            color: isDark
                                ? AppTheme.vipGoldDark
                                : AppTheme.vipGoldLight,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  '$statusLabel${result.arrivalMinute != null ? ' · minute ${result.arrivalMinute}' : ''}',
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '+$points pts',
            style: TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Persistent Events Panel (Screen 3: Bottom action panel)
// ---------------------------------------------------------------------------
class _PersistentEventsBar extends StatelessWidget {
  final RideSimulationState ride;

  const _PersistentEventsBar({required this.ride});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _EventQuickButton(
                icon: Icons.traffic_rounded,
                label: 'Traffic Jam',
                color: isDark
                    ? AppTheme.statusSkippedDark
                    : AppTheme.statusSkippedLight,
                onPressed: () => _chooseTrafficDelay(context),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _EventQuickButton(
                icon: Icons.person_off_rounded,
                label: 'Unavailable',
                color: isDark
                    ? AppTheme.statusLateDark
                    : AppTheme.statusLateLight,
                onPressed: () => _chooseUnavailableCustomer(context, ride),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _EventQuickButton(
                icon: Icons.add_shopping_cart_rounded,
                label: 'New Order',
                color: isDark
                    ? const Color(0xFF60A5FA)
                    : const Color(0xFF2563EB),
                onPressed: () {
                  context.read<SimulationBloc>().add(
                    InjectSimulationEvent(RideEvent.newOrder()),
                  );
                  _showFeedback(context, 'New order added from JSON');
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _chooseTrafficDelay(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Traffic Jam Delay (+X min)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Adds X minutes to every trip that has not started yet. Successive events add up.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final min in [5, 10, 15]) ...[
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () {
                          Navigator.pop(sheetContext);
                          context.read<SimulationBloc>().add(
                            InjectSimulationEvent(RideEvent.traffic(min)),
                          );
                          _showFeedback(
                            context,
                            '+$min min traffic delay applied',
                          );
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          '+$min min',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                    if (min != 15) const SizedBox(width: 10),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _chooseUnavailableCustomer(
    BuildContext context,
    RideSimulationState ride,
  ) {
    final availableOrderIds = <String>{
      if (ride.currentDestination != null) ride.currentDestination!,
      ...ride.remainingOrders.map((o) => o.id),
    }.toList();

    if (availableOrderIds.isEmpty) {
      _showFeedback(context, 'No active orders available to skip');
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Customer Not Available',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select which customer is unavailable. If already riding to them, the trip continues but the 2-minute handover is skipped.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 14),
              for (final id in availableOrderIds)
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  leading: const CircleAvatar(
                    child: Icon(Icons.person_off_rounded),
                  ),
                  title: Text(
                    'Customer $id${id == ride.currentDestination ? ' (Current stop)' : ''}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    context.read<SimulationBloc>().add(
                      InjectSimulationEvent(RideEvent.customerUnavailable(id)),
                    );
                    _showFeedback(context, 'Customer $id marked unavailable');
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showFeedback(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

class _EventQuickButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _EventQuickButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: color,
        side: BorderSide(color: color.withValues(alpha: 0.5)),
        padding: const EdgeInsets.symmetric(vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      icon: Icon(icon, size: 16),
      label: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. Result Screen Modal (Screen 4: Shown automatically when done)
// ---------------------------------------------------------------------------
class _ResultModal extends StatelessWidget {
  final RideSimulationState ride;

  const _ResultModal({required this.ride});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CircleAvatar(
                  backgroundColor: isDark
                      ? const Color(0xFF064E3B)
                      : const Color(0xFFD1FAE5),
                  child: Icon(
                    Icons.celebration_rounded,
                    color: isDark
                        ? AppTheme.statusOnTimeDark
                        : AppTheme.statusOnTimeLight,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Delivery Run Completed!',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Completed in ${ride.currentMinute} simulated minutes',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Result Summary in clear cards
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Final Score',
                    value: '${ride.totalScore}',
                    unit: 'pts',
                    color: isDark
                        ? AppTheme.statusSkippedDark
                        : AppTheme.statusSkippedLight,
                    icon: Icons.stars_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    title: 'On Time',
                    value: '${ride.onTimeCount}',
                    unit: 'orders',
                    color: isDark
                        ? AppTheme.statusOnTimeDark
                        : AppTheme.statusOnTimeLight,
                    icon: Icons.check_circle_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _SummaryCard(
                    title: 'Delivered Late',
                    value: '${ride.lateCount}',
                    unit: 'orders',
                    color: isDark
                        ? AppTheme.statusLateDark
                        : AppTheme.statusLateLight,
                    icon: Icons.warning_rounded,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _SummaryCard(
                    title: 'Skipped',
                    value: '${ride.skippedCount}',
                    unit: 'orders',
                    color: isDark
                        ? AppTheme.statusSkippedDark
                        : AppTheme.statusSkippedLight,
                    icon: Icons.skip_next_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: isDark
                      ? AppTheme.brandSecondary
                      : AppTheme.brandPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Dismiss Summary',
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final Color color;
  final IconData icon;

  const _SummaryCard({
    required this.title,
    required this.value,
    required this.unit,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                unit,
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RideCompletedCard extends StatelessWidget {
  final RideSimulationState ride;
  final VoidCallback onViewSummary;

  const _RideCompletedCard({required this.ride, required this.onViewSummary});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isDark
              ? [const Color(0xFF064E3B), const Color(0xFF065F46)]
              : [const Color(0xFF059669), const Color(0xFF10B981)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.celebration_rounded, color: Colors.white, size: 24),
              SizedBox(width: 8),
              Text(
                'Ride Completed Successfully!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Finished at minute ${ride.currentMinute} with final score ${ride.totalScore} points.',
            style: const TextStyle(color: Colors.white70, fontSize: 13),
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: onViewSummary,
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.white,
              side: const BorderSide(color: Colors.white70),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.summarize_rounded, size: 18),
            label: const Text('View Full Breakdown'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. Speed Selector (1x, 5x, 10x)
// ---------------------------------------------------------------------------
class _SpeedSelector extends StatelessWidget {
  final int currentSpeed;
  final ValueChanged<int> onSelected;

  const _SpeedSelector({required this.currentSpeed, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return PopupMenuButton<int>(
      tooltip: 'Simulation clock speed',
      initialValue: currentSpeed,
      onSelected: onSelected,
      itemBuilder: (_) => const [
        PopupMenuItem(value: 1, child: Text('1× Normal Speed')),
        PopupMenuItem(value: 5, child: Text('5× Fast Speed')),
        PopupMenuItem(value: 10, child: Text('10× Ultra Speed')),
      ],
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.speed_rounded, size: 16),
            const SizedBox(width: 4),
            Text(
              '$currentSpeed×',
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard(this.message);

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.errorContainer,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Icon(
          Icons.error_outline_rounded,
          color: Theme.of(context).colorScheme.onErrorContainer,
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            message,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onErrorContainer,
            ),
          ),
        ),
      ],
    ),
  );
}
