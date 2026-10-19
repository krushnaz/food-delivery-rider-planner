import 'dart:convert';

import 'package:flutter/services.dart';

import '../../domain/entities/planner_data.dart';
import '../models/planner_data.dart';

class OrderLocalDataSource {
  final String assetPath;

  const OrderLocalDataSource({
    this.assetPath = 'assets/data/orders.json',
  });

  Future<PlannerData> loadPlannerData([String? path]) async {
    final effectivePath = path ?? assetPath;
    final jsonString = await rootBundle.loadString(effectivePath);

    final decoded = jsonDecode(jsonString);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'The planner JSON must contain a JSON object.',
      );
    }

    return PlannerDataModel.fromJson(decoded);
  }
}
