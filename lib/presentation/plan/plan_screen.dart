import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/delivery_order.dart';
import '../../domain/entities/planner_data.dart';
import '../../domain/entities/route_plan.dart';
import 'plan_bloc.dart';
import 'plan_event.dart';
import 'plan_state.dart';

class PlanScreen extends StatefulWidget {
  final ValueChanged<PlannerData>? onStartRide;
  const PlanScreen({super.key, this.onStartRide});

  @override
  State<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends State<PlanScreen> {
  @override
  void initState() {
    super.initState();
    context.read<PlanBloc>().add(const LoadPlannerData());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Icon(
              Icons.delivery_dining_rounded,
              color: isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary,
              size: 30,
            ),
            const SizedBox(width: 8),
            const Text(
              'Rider',
              style: TextStyle(fontWeight: FontWeight.w900),
            ),
            Text(
              'Planner',
              style: TextStyle(
                color: isDark ? AppTheme.brandSecondary : AppTheme.brandPrimary,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reload data',
            onPressed: () =>
                context.read<PlanBloc>().add(const LoadPlannerData()),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: BlocBuilder<PlanBloc, PlanState>(
        builder: (context, state) {
          if (state.status == PlanStatus.initial ||
              state.status == PlanStatus.loading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.status == PlanStatus.failure && state.data == null) {
            return _Message(
              message: state.errorMessage ?? 'Could not load orders.',
              retry: () =>
                  context.read<PlanBloc>().add(const LoadPlannerData()),
            );
          }

          final data = state.data;
          if (data == null) {
            return const _Message(message: 'No planner data available.');
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [const Color(0xFFB91C1C), const Color(0xFFC2410C)]
                        : [AppTheme.brandPrimary, AppTheme.brandSecondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(26),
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
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'RIDER HUB DISPATCH',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Optimized Delivery Planner',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Maximise your delivery points before deadlines hit.',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        _HeroStat(
                          value: '${data.orders.length}',
                          label: 'ACTIVE ORDERS',
                          icon: Icons.inventory_2_outlined,
                        ),
                        const SizedBox(width: 10),
                        _HeroStat(
                          value: '${data.handoverMinutes} min',
                          label: 'HANDOVER TIME',
                          icon: Icons.timer_outlined,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Orders to deliver',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _Pill(
                    text: '${data.orders.length} orders',
                    icon: Icons.receipt_long_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (data.orders.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(22),
                    child: Center(child: Text('No active orders')),
                  ),
                )
              else
                for (final order in data.orders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _OrderCard(order: order),
                  ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: FilledButton.icon(
                  onPressed: state.status == PlanStatus.planning
                      ? null
                      : () => context.read<PlanBloc>().add(
                            const CalculateRoute(),
                          ),
                  style: FilledButton.styleFrom(
                    backgroundColor: isDark
                        ? AppTheme.brandSecondary
                        : AppTheme.brandPrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  icon: state.status == PlanStatus.planning
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.alt_route_rounded),
                  label: Text(
                    state.status == PlanStatus.planning
                        ? 'Calculating optimal route…'
                        : 'Plan Route',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              if (state.status == PlanStatus.failure &&
                  state.errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    state.errorMessage!,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              if (state.plan != null) ...[
                const SizedBox(height: 24),
                _RouteResult(
                  plan: state.plan!,
                  data: data,
                  onStartRide: widget.onStartRide,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String value, label;
  final IconData icon;
  const _HeroStat({
    required this.value,
    required this.label,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: .16),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Row(
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 17,
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 8,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _OrderCard extends StatelessWidget {
  final DeliveryOrder order;
  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final vipBg = isDark ? AppTheme.vipBgDark : AppTheme.vipBgLight;
    final vipFg = isDark ? AppTheme.vipGoldDark : AppTheme.vipGoldLight;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: c.outlineVariant.withValues(alpha: .55)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: order.isVip ? vipBg : c.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Icon(
              order.isVip
                  ? Icons.workspace_premium_rounded
                  : Icons.receipt_long_rounded,
              color: order.isVip ? vipFg : c.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Order ${order.id}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (order.isVip) ...[
                      const SizedBox(width: 7),
                      const _Pill(
                        text: 'VIP (3 pts)',
                        icon: Icons.star_rounded,
                        warm: true,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  children: [
                    _Pill(
                      text: 'Deadline: min ${order.deadlineMinute}',
                      icon: Icons.alarm_rounded,
                    ),
                    _Pill(
                      text:
                          '${order.points} ${order.points == 1 ? 'pt' : 'pts'}',
                      icon: Icons.stars_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final IconData icon;
  final bool warm;
  const _Pill({required this.text, required this.icon, this.warm = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = warm
        ? (isDark ? AppTheme.vipBgDark : AppTheme.vipBgLight)
        : theme.colorScheme.surfaceContainerHighest;

    final fg = warm
        ? (isDark ? AppTheme.vipGoldDark : AppTheme.vipGoldLight)
        : theme.colorScheme.onSurfaceVariant;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: fg),
          const SizedBox(width: 4),
          Text(
            text,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _RouteResult extends StatelessWidget {
  final RoutePlan plan;
  final PlannerData data;
  final ValueChanged<PlannerData>? onStartRide;

  const _RouteResult({
    required this.plan,
    required this.data,
    this.onStartRide,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.outlineVariant.withValues(alpha: .6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: isDark
                    ? const Color(0xFF064E3B)
                    : const Color(0xFFD1FAE5),
                child: Icon(
                  Icons.alt_route_rounded,
                  color: isDark
                      ? const Color(0xFF34D399)
                      : const Color(0xFF059669),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Optimized Route',
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const Text(
                      'Evaluated all permutations for maximum score',
                      style: TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: c.surfaceContainerHighest.withValues(alpha: .55),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 6,
              runSpacing: 8,
              children: [
                const _RouteChip('HUB', hub: true),
                for (final id in plan.routeIds) ...[
                  Icon(Icons.arrow_forward_rounded, size: 15, color: c.outline),
                  _RouteChip(id),
                ],
              ],
            ),
          ),
          const SizedBox(height: 13),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  label: 'Projected score',
                  value: '${plan.totalScore} pts',
                  icon: Icons.stars_rounded,
                  iconColor: isDark
                      ? AppTheme.statusSkippedDark
                      : AppTheme.statusSkippedLight,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _Metric(
                  label: 'Finish time',
                  value: '${plan.finishMinute} min',
                  icon: Icons.schedule_rounded,
                  iconColor: isDark
                      ? AppTheme.statusOnTimeDark
                      : AppTheme.statusOnTimeLight,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'STOP-BY-STOP SCHEDULE',
            style: TextStyle(
              fontSize: 10,
              letterSpacing: 1,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < plan.stops.length; i++)
            _StopRow(stop: plan.stops[i], last: i == plan.stops.length - 1),
          if (plan.stops.isEmpty)
            const Text('No delivery stops in this route.'),
          if (onStartRide != null) ...[
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                onPressed: () => onStartRide!(data),
                style: FilledButton.styleFrom(
                  backgroundColor: isDark
                      ? AppTheme.brandSecondary
                      : AppTheme.brandPrimary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.play_circle_fill_rounded),
                label: const Text(
                  'Start Live Ride Simulation',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RouteChip extends StatelessWidget {
  final String label;
  final bool hub;
  const _RouteChip(this.label, {this.hub = false});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final bg = hub
        ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5))
        : theme.colorScheme.surface;

    final fg = hub
        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF059669))
        : theme.colorScheme.onSurface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: hub
              ? (isDark ? const Color(0xFF047857) : const Color(0xFFA7F3D0))
              : theme.colorScheme.outlineVariant,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w900,
          color: fg,
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color iconColor;

  const _Metric({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(15),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 22),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 10,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StopRow extends StatelessWidget {
  final PlannedStop stop;
  final bool last;
  const _StopRow({required this.stop, required this.last});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ok = stop.isOnTime;
    final color = ok
        ? (isDark ? AppTheme.statusOnTimeDark : AppTheme.statusOnTimeLight)
        : (isDark ? AppTheme.statusLateDark : AppTheme.statusLateLight);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 26,
            child: Column(
              children: [
                Icon(
                  ok ? Icons.check_circle_rounded : Icons.warning_rounded,
                  color: color,
                  size: 19,
                ),
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer ${stop.orderId}',
                          style: const TextStyle(fontWeight: FontWeight.w900),
                        ),
                        Text(
                          'Arrival min ${stop.arrivalMinute} · Leave min ${stop.leaveMinute}',
                          style: TextStyle(
                            fontSize: 11,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            ok
                                ? Icons.check_circle_outline_rounded
                                : Icons.error_outline_rounded,
                            size: 13,
                            color: color,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            ok ? 'On time' : 'Late',
                            style: TextStyle(
                              color: color,
                              fontWeight: FontWeight.w900,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '+${stop.earnedPoints} pts',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String message;
  final VoidCallback? retry;
  const _Message({required this.message, this.retry});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 44),
              const SizedBox(height: 12),
              Text(message, textAlign: TextAlign.center),
              if (retry != null) ...[
                const SizedBox(height: 16),
                FilledButton(onPressed: retry, child: const Text('Try again')),
              ],
            ],
          ),
        ),
      );
}
