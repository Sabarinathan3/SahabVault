import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_service.dart';

/// Caches critical document metadata locally for offline / emergency access.
/// The raw encrypted file is NOT cached — only the metadata (name, expiry, risk).
class EmergencyModeService {
  static const _cacheKey = 'emergency_docs_cache';
  static const _cachedAtKey = 'emergency_docs_cached_at';

  final DatabaseService _dbService = DatabaseService();

  /// Save a snapshot of all compliance records to device storage.
  Future<void> cacheDocumentsLocally() async {
    final prefs = await SharedPreferences.getInstance();
    final records = await _dbService.getComplianceRecords();

    final simplified = records.map((r) => {
      'file_name': r['documents']?['file_name'] ?? 'Unknown',
      'risk_level': r['risk_level'] ?? 'UNKNOWN',
      'expiry_date': r['expiry_date'],
    }).toList();

    await prefs.setString(_cacheKey, jsonEncode(simplified));
    await prefs.setString(_cachedAtKey, DateTime.now().toIso8601String());
  }

  /// Load cached documents — works fully offline.
  Future<List<Map<String, dynamic>>> getCachedDocuments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null) return [];

    final decoded = jsonDecode(raw) as List;
    return decoded.cast<Map<String, dynamic>>();
  }

  /// Returns when the cache was last refreshed, or null if never.
  Future<DateTime?> getCachedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cachedAtKey);
    if (raw == null) return null;
    return DateTime.parse(raw);
  }

  /// Clear the local cache.
  Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_cacheKey);
    await prefs.remove(_cachedAtKey);
  }
}
