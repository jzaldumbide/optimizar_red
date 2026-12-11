import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/network_models.dart';

/// Persists past network diagnostics so users can compare Before vs. After optimization.
class HistoryStorageService {
  const HistoryStorageService();

  static const String _key = 'optimizar_red_history_v1';
  static const int _maxItems = 20;

  Future<List<DiagnosticSummary>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(DiagnosticSummary.fromJson)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<DiagnosticSummary>> saveEntry(DiagnosticSummary summary) async {
    final current = await loadHistory();
    final updated = [summary, ...current].take(_maxItems).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    return updated;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
