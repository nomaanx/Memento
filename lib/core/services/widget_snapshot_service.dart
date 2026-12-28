import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class WidgetSnapshot {
  final String paceDeltaText;
  final String paceStatus; // on_pace | behind
  final String nextProtectedLabel;
  final String topTaskTitle;
  final String topTaskLeverage;

  const WidgetSnapshot({
    required this.paceDeltaText,
    required this.paceStatus,
    required this.nextProtectedLabel,
    required this.topTaskTitle,
    required this.topTaskLeverage,
  });

  Map<String, dynamic> toJson() => {
        'paceDeltaText': paceDeltaText,
        'paceStatus': paceStatus,
        'nextProtectedLabel': nextProtectedLabel,
        'topTaskTitle': topTaskTitle,
        'topTaskLeverage': topTaskLeverage,
      };
}

class WidgetSnapshotService {
  static const String prefsKey = 'widget_snapshot_json';

  static Future<void> saveSnapshot(WidgetSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(prefsKey, jsonEncode(snapshot.toJson()));
  }
}
