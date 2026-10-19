import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/theme/app_theme.dart';
import 'di/injection.dart';
import 'domain/entities/planner_data.dart';
import 'domain/services/route_planner.dart';
import 'domain/usecases/ride_simulator.dart';
import 'presentation/plan/plan_bloc.dart';
import 'presentation/plan/plan_screen.dart';
import 'presentation/simulation/simulation_bloc.dart';
import 'presentation/simulation/simulation_event.dart';
import 'presentation/simulation/simulation_screen.dart';

void main() {
  runZonedGuarded(
    () {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.presentError(details);
        debugPrint('========== FLUTTER UI ERROR ==========');
        debugPrint('Error: ${details.exception}');
        debugPrint('Library: ${details.library ?? "Unknown"}');
        debugPrint('Context: ${details.context}');
        debugPrint('Stack trace:\n${details.stack ?? "No stack trace"}');
        debugPrint('======================================');
      };

      PlatformDispatcher.instance.onError = (
        Object error,
        StackTrace stack,
      ) {
        debugPrint('========== UNCAUGHT PLATFORM ERROR ==========');
        debugPrint('Error: $error');
        debugPrint('Stack trace:\n$stack');
        debugPrint('=============================================');
        return true;
      };

      configureDependencies();
      runApp(const RiderPlannerApp());
    },
    (Object error, StackTrace stack) {
      debugPrint('========== UNCAUGHT ASYNC ERROR ==========');
      debugPrint('Error: $error');
      debugPrint('Stack trace:\n$stack');
      debugPrint('==========================================');
    },
  );
}

class RiderPlannerApp extends StatelessWidget {
  const RiderPlannerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Food Delivery Rider Planner',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      home: Builder(
        builder: (navigatorContext) {
          return BlocProvider(
            create: (_) => PlanBloc(
              loadOrders: getIt(),
              routePlanner: getIt(),
            ),
            child: PlanScreen(
              onStartRide: (PlannerData data) {
                final simulator = RideSimulator(
                  planner: getIt<RoutePlanner>(),
                  handoverMinutes: data.handoverMinutes,
                  travelMinutes: data.travelMinutes,
                  newOrders: data.newOrders,
                );

                Navigator.of(navigatorContext).push(
                  MaterialPageRoute<void>(
                    builder: (_) => BlocProvider(
                      create: (_) => SimulationBloc(
                        simulator: simulator,
                      )..add(StartSimulation(data.orders)),
                      child: const SimulationScreen(),
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
