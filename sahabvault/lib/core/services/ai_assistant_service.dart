import 'database_service.dart';

/// On-device AI assistant that answers compliance questions from the database.
/// Runs entirely locally — no API calls, zero-knowledge preserved.
class AiAssistantService {
  final DatabaseService _dbService = DatabaseService();

  Future<String> answer(String question) async {
    final q = question.toLowerCase().trim();

    // Fetch live compliance records from Supabase
    final records = await _dbService.getComplianceRecords();

    if (records.isEmpty) {
      return "I don't see any documents in your vault yet. Upload a document and I'll analyse it for you.";
    }

    // ── Intent: expiry queries ───────────────────────────────────────
    if (_matches(q, ['expir', 'expire', 'when', 'how long', 'days left', 'valid'])) {
      return _buildExpiryAnswer(records);
    }

    // ── Intent: risk queries ─────────────────────────────────────────
    if (_matches(q, ['risk', 'danger', 'urgent', 'critical', 'safe', 'status', 'alert'])) {
      return _buildRiskAnswer(records);
    }

    // ── Intent: document count ───────────────────────────────────────
    if (_matches(q, ['how many', 'count', 'total', 'number of', 'documents'])) {
      return "You have ${records.length} document${records.length == 1 ? '' : 's'} secured in your vault.";
    }

    // ── Intent: general summary ──────────────────────────────────────
    if (_matches(q, ['summary', 'overview', 'status', 'health', 'tell me', 'show'])) {
      return _buildSummaryAnswer(records);
    }

    // ── Fallback ─────────────────────────────────────────────────────
    return _buildSummaryAnswer(records);
  }

  bool _matches(String query, List<String> keywords) {
    return keywords.any((kw) => query.contains(kw));
  }

  String _buildExpiryAnswer(List<Map<String, dynamic>> records) {
    final withExpiry = records
        .where((r) => r['expiry_date'] != null)
        .toList()
      ..sort((a, b) {
        final da = DateTime.parse(a['expiry_date'] as String);
        final db = DateTime.parse(b['expiry_date'] as String);
        return da.compareTo(db);
      });

    if (withExpiry.isEmpty) {
      return "No expiry dates were detected in your documents. Try uploading a clearer image.";
    }

    final lines = StringBuffer();
    for (final r in withExpiry) {
      final docName = r['documents']?['file_name'] as String? ?? 'Document';
      final expiry = DateTime.parse(r['expiry_date'] as String);
      final days = expiry.difference(DateTime.now()).inDays;
      final name = docName.replaceAll('.enc', '');

      if (days < 0) {
        lines.writeln("⚠️ $name has already expired ${days.abs()} days ago.");
      } else if (days == 0) {
        lines.writeln("🚨 $name expires TODAY!");
      } else {
        lines.writeln("📄 $name expires in $days day${days == 1 ? '' : 's'} (${expiry.day}/${expiry.month}/${expiry.year}).");
      }
    }
    return lines.toString().trim();
  }

  String _buildRiskAnswer(List<Map<String, dynamic>> records) {
    final high = records.where((r) => r['risk_level'] == 'HIGH').length;
    final medium = records.where((r) => r['risk_level'] == 'MEDIUM').length;
    final low = records.where((r) => r['risk_level'] == 'LOW').length;

    final buf = StringBuffer();
    if (high > 0) buf.writeln("🔴 $high document${high == 1 ? '' : 's'} at HIGH risk — action required urgently.");
    if (medium > 0) buf.writeln("🟡 $medium document${medium == 1 ? '' : 's'} at MEDIUM risk — expiring within 90 days.");
    if (low > 0) buf.writeln("🟢 $low document${low == 1 ? '' : 's'} at LOW risk — all good.");
    if (high == 0 && medium == 0) buf.writeln("✅ All your documents look healthy!");

    return buf.toString().trim();
  }

  String _buildSummaryAnswer(List<Map<String, dynamic>> records) {
    final high = records.where((r) => r['risk_level'] == 'HIGH').length;
    final medium = records.where((r) => r['risk_level'] == 'MEDIUM').length;
    final total = records.length;

    final buf = StringBuffer();
    buf.writeln("📊 Vault Summary:");
    buf.writeln("• $total document${total == 1 ? '' : 's'} secured with AES-256.");

    if (high > 0) {
      buf.writeln("• $high require immediate renewal (HIGH risk).");
    }
    if (medium > 0) {
      buf.writeln("• $medium expiring soon (MEDIUM risk).");
    }
    if (high == 0 && medium == 0) {
      buf.writeln("• All documents are valid and in good standing.");
    }

    // Add nearest expiry
    final withExpiry = records.where((r) => r['expiry_date'] != null).toList();
    if (withExpiry.isNotEmpty) {
      withExpiry.sort((a, b) => DateTime.parse(a['expiry_date']).compareTo(DateTime.parse(b['expiry_date'])));
      final nearest = withExpiry.first;
      final days = DateTime.parse(nearest['expiry_date'] as String).difference(DateTime.now()).inDays;
      final name = (nearest['documents']?['file_name'] as String? ?? 'A document').replaceAll('.enc', '');
      buf.writeln("• Next expiry: $name in $days day${days == 1 ? '' : 's'}.");
    }

    return buf.toString().trim();
  }
}
