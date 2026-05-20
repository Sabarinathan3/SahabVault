import 'dart:math';
// ignore: unused_import
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

/// Generates expiry-based share tokens stored in Supabase.
/// Recipients can view document metadata via a token — never the raw file.
class SharingService {
  final client = SupabaseService.client;

  static const _tokenLength = 32;

  String _generateToken() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final rng = Random.secure();
    return List.generate(_tokenLength, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  /// Create a share token for [docId] that expires after [hours].
  Future<String> createShareToken(String docId, {int hours = 24}) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final token = _generateToken();
    final expiresAt = DateTime.now().toUtc().add(Duration(hours: hours));

    await client.from('share_tokens').insert({
      'doc_id': docId,
      'user_id': user.id,
      'token': token,
      'expires_at': expiresAt.toIso8601String(),
    });

    // Return a deep-link style URL (you can swap with your custom domain)
    return 'https://sahabvault.app/share?token=$token';
  }

  /// Validate a token and return document metadata if still valid.
  Future<Map<String, dynamic>?> validateToken(String token) async {
    final result = await client
        .from('share_tokens')
        .select('*, documents(file_name, doc_type)')
        .eq('token', token)
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .maybeSingle();

    return result;
  }

  /// Revoke all active tokens for a document.
  Future<void> revokeTokensForDocument(String docId) async {
    await client.from('share_tokens').delete().eq('doc_id', docId);
  }
}
