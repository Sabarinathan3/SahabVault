import 'dart:io';
import 'package:path/path.dart' as path;
// ignore: unused_import
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';

class StorageService {
  final client = SupabaseService.client;

  Future<void> uploadFile(File file) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception("User not logged in");

    final fileName = path.basename(file.path);
    final filePath = '${user.id}/$fileName'; // IMPORTANT

    await client.storage
        .from('vault-docs')
        .upload(filePath, file);
  }

  Future<List<FileObject>> listFiles() async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception("User not logged in");
    
    return await client.storage.from('vault-docs').list(path: user.id);
  }

  Future<void> deleteFile(String fileName) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception("User not logged in");
    
    await client.storage.from('vault-docs').remove(['${user.id}/$fileName']);
  }
}