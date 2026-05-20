import 'dart:io';
// ignore: unused_import
import 'package:cryptography/cryptography.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class EncryptionService {
  final _storage = const FlutterSecureStorage();
  
  // Storage key for our master secret
  static const _masterKeyStorageId = 'sahab_vault_master_key';

  /// Generates or retrieves a master key from secure storage.
  /// This ensures zero-knowledge as the key is only on-device.
  Future<encrypt.Key> _getOrGenerateMasterKey() async {
    String? storedKey = await _storage.read(key: _masterKeyStorageId);
    
    if (storedKey == null) {
      // Generate a new 32-byte (256-bit) random key
      final key = encrypt.Key.fromSecureRandom(32);
      await _storage.write(key: _masterKeyStorageId, value: key.base64);
      return key;
    }
    
    return encrypt.Key.fromBase64(storedKey);
  }

  /// Encrypts a file using AES-256-CBC.
  /// The key is derived on-device and never leaves the app.
  Future<EncryptedFileResult> encryptFile(File file) async {
    final masterKey = await _getOrGenerateMasterKey();
    final iv = encrypt.IV.fromLength(16);
    final encrypter = encrypt.Encrypter(encrypt.AES(masterKey, mode: encrypt.AESMode.cbc));
    
    final fileBytes = await file.readAsBytes();
    final encrypted = encrypter.encryptBytes(fileBytes, iv: iv);
    
    final tempDir = await getTemporaryDirectory();
    final originalName = path.basename(file.path);
    final encryptedFile = File(path.join(tempDir.path, '$originalName.enc'));
    
    await encryptedFile.writeAsBytes(encrypted.bytes);
    
    return EncryptedFileResult(
      file: encryptedFile,
      iv: iv.base64,
      originalName: originalName,
    );
  }

  /// Decrypts a file using the on-device master key.
  Future<File> decryptFile(File encryptedFile, String base64Iv, String originalName) async {
    final masterKey = await _getOrGenerateMasterKey();
    final iv = encrypt.IV.fromBase64(base64Iv);
    final encrypter = encrypt.Encrypter(encrypt.AES(masterKey, mode: encrypt.AESMode.cbc));
    
    final encryptedBytes = await encryptedFile.readAsBytes();
    final decryptedBytes = encrypter.decryptBytes(encrypt.Encrypted(encryptedBytes), iv: iv);
    
    final tempDir = await getTemporaryDirectory();
    final decryptedFile = File(path.join(tempDir.path, 'decrypted_$originalName'));
    
    await decryptedFile.writeAsBytes(decryptedBytes);
    
    return decryptedFile;
  }
}

class EncryptedFileResult {
  final File file;
  final String iv;
  final String originalName;

  EncryptedFileResult({
    required this.file,
    required this.iv,
    required this.originalName,
  });
}
