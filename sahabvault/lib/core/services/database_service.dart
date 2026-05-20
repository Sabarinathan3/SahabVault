import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';
import 'ocr_service.dart';

class DatabaseService {
  final client = SupabaseService.client;
  static const _vaultCacheKey = 'vault_documents_cache';

  Future<void> saveDocumentAndCompliance({
    required String fileName,
    required String filePath,
    required String iv,
    required OcrResult ocrResult,
  }) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception("User not logged in");

    // 1. Insert into documents table
    final docResponse = await client.from('documents').insert({
      'user_id': user.id,
      'file_name': fileName,
      'file_path': filePath,
      'doc_type': ocrResult.docType,
      'doc_number': ocrResult.documentNumber,
      'is_encrypted': true,
      'encryption_iv': iv,
      'encryption_algo': 'AES-256-CBC',
      'key_version': 1,
    }).select('id').single();

    final docId = docResponse['id'];

    // 2. Insert into compliance_records table
    await client.from('compliance_records').insert({
      'doc_id': docId,
      'user_id': user.id,
      'expiry_date': ocrResult.expiryDate?.toIso8601String(),
      'risk_level': ocrResult.riskLevel,
    });
    
    // Clear cache after new upload
    _clearCache();
  }

  Future<List<Map<String, dynamic>>> getVaultDocuments({bool useCache = true}) async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    if (useCache) {
      final cached = await _getCachedDocs();
      if (cached != null) return cached;
    }

    final docs = await client
        .from('documents')
        .select('''
          *,
          compliance_records ( risk_level, expiry_date )
        ''')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
    
    _setCache(docs);
    return docs;
  }

  Future<List<Map<String, dynamic>>> getComplianceRecords() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    return await client
        .from('compliance_records')
        .select('''
          *,
          documents ( file_name )
        ''')
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
  }

  // --- Caching Logic ---

  Future<void> _setCache(List<Map<String, dynamic>> docs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_vaultCacheKey, jsonEncode(docs));
  }

  Future<List<Map<String, dynamic>>?> _getCachedDocs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? cachedString = prefs.getString(_vaultCacheKey);
      if (cachedString != null) {
        return List<Map<String, dynamic>>.from(jsonDecode(cachedString));
      }
    } catch (e) {
      // Ignore cache errors
    }
    return null;
  }

  Future<void> _clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_vaultCacheKey);
  }
}
