// ignore_for_file: curly_braces_in_flow_control_structures, duplicate_ignore, unused_import

import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/services/storage_service.dart';
import '../../core/services/encryption_service.dart';
import '../../core/services/ocr_service.dart';
import '../../core/services/database_service.dart';
import '../../core/services/sharing_service.dart';
import '../../core/services/biometric_auth_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/risk_badge.dart';
import '../../shared/widgets/skeleton_loader.dart';
import '../../shared/widgets/animated_list_item.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({super.key});

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  final StorageService _storageService = StorageService();
  final DatabaseService _databaseService = DatabaseService();
  final SharingService _sharingService = SharingService();
  final BiometricAuthService _biometricService = BiometricAuthService();
  
  bool _isAuthenticated = false;
  List<Map<String, dynamic>> _documents = [];
  List<Map<String, dynamic>> _filteredDocuments = [];
  
  bool _isLoading = true;
  bool _isUploading = false;
  String _selectedFilter = 'All';

  List<String> get _filters => [
    'vault.all'.tr(),
    'vault.id'.tr(),
    'vault.passport'.tr(),
    'vault.visa'.tr(),
    'vault.other'.tr()
  ];

  @override
  void initState() {
    super.initState();
    // Delay slightly to ensure translations are loaded before first filter set
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        setState(() => _selectedFilter = _filters.first);
      }
    });
    _authenticate();
    _fetchDocuments();
  }

  Future<void> _authenticate() async {
    final available = await _biometricService.isBiometricAvailable();
    if (available) {
      final success = await _biometricService.authenticate();
      if (mounted) {
        setState(() => _isAuthenticated = success);
        if (!success) {
          // If auth failed, we might want to navigate back or show a lock screen
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Authentication required to access the vault")),
          );
        }
      }
    } else {
      // No biometrics, maybe allow pin or just proceed for demo
      if (mounted) setState(() => _isAuthenticated = true);
    }
  }

  Future<void> _fetchDocuments() async {
    setState(() => _isLoading = true);
    try {
      final docs = await _databaseService.getVaultDocuments();
      if (mounted) {
        setState(() {
          _documents = docs;
          _applyFilter(_selectedFilter);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading vault: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      if (filter == 'vault.all'.tr()) {
        _filteredDocuments = _documents;
      } else {
        _filteredDocuments = _documents.where((doc) {
          final type = (doc['doc_type'] as String?)?.toUpperCase() ?? 'OTHER';
          // Reverse-map translation roughly for matching
          String filterKey = filter;
          if (filter == 'vault.id'.tr()) filterKey = 'ID';
          else if (filter == 'vault.passport'.tr()) filterKey = 'PASSPORT';
          // ignore: curly_braces_in_flow_control_structures
          else if (filter == 'vault.visa'.tr()) filterKey = 'VISA';
          else filterKey = 'OTHER';
          
          return type.contains(filterKey);
        }).toList();
      }
    });
  }

  Future<void> _pickAndUpload() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null) return;

    final originalFile = File(result.files.single.path!);

    setState(() => _isUploading = true);
    try {
      final ocrService = OcrService();
      final ocrResult = await ocrService.extractDocumentData(originalFile);
      ocrService.dispose();

      final encryptionService = EncryptionService();
      
      // Compress if it's an image
      File fileToUpload = originalFile;
      final extension = path.extension(originalFile.path).toLowerCase();
      if (extension == '.jpg' || extension == '.jpeg' || extension == '.png') {
        final tempDir = await getTemporaryDirectory();
        final targetPath = path.join(tempDir.path, "compressed_${path.basename(originalFile.path)}");
        final compressedFile = await FlutterImageCompress.compressAndGetFile(
          originalFile.absolute.path,
          targetPath,
          quality: 70,
        );
        if (compressedFile != null) {
          fileToUpload = File(compressedFile.path);
        }
      }

      final encryptedData = await encryptionService.encryptFile(fileToUpload);

      await _storageService.uploadFile(encryptedData.file);
      
      final user = Supabase.instance.client.auth.currentUser;
      await _databaseService.saveDocumentAndCompliance(
        fileName: encryptedData.originalName,
        filePath: '${user!.id}/${encryptedData.originalName}',
        iv: encryptedData.iv,
        ocrResult: ocrResult,
      );

      await _fetchDocuments();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Secured & Scanned! Risk: ${ocrResult.riskLevel}"),
            backgroundColor: AppColors.riskLow,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Upload failed: $e")),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _deleteDocument(String docId, String fileName) async {
    try {
      await Supabase.instance.client.from('documents').delete().eq('id', docId);
      await _storageService.deleteFile(fileName);
      await _fetchDocuments();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error deleting: $e")),
        );
      }
    }
  }

  void _showShareSheet(String docId, String fileName) {
    int selectedHours = 24;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.bgWhite,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2))
                ),
              ),
              const SizedBox(height: 20),
              Text('vault.share'.tr(), style: AppTextStyles.heading),
              const SizedBox(height: 4),
              Text(fileName.replaceAll('.enc', ''), style: AppTextStyles.bodySmall),
              const SizedBox(height: 20),
              Text('vault.link_expires'.tr(), style: AppTextStyles.label),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [1, 6, 24, 72].map((h) {
                  final label = h == 1 ? '1 hour' : h < 24 ? '$h hours' : '${h ~/ 24} day${h > 24 ? 's' : ''}';
                  final selected = selectedHours == h;
                  return ChoiceChip(
                    label: Text(label),
                    selected: selected,
                    onSelected: (_) => setSheetState(() => selectedHours = h),
                    selectedColor: AppColors.surfaceAlt,
                    labelStyle: TextStyle(
                      color: selected ? AppColors.primary : AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(color: selected ? AppColors.primary : AppColors.border),
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.link, color: Colors.white),
                  label: Text('vault.generate_link'.tr()),
                  onPressed: () async {
                    Navigator.pop(ctx);
                    try {
                      final link = await _sharingService.createShareToken(docId, hours: selectedHours);
                      await Clipboard.setData(ClipboardData(text: link));
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: const Text("🔗 Link copied to clipboard!"),
                            backgroundColor: AppColors.riskLow,
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text("Share failed: $e")),
                        );
                      }
                    }
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return ListView.builder(
      physics: const NeverScrollableScrollPhysics(),
      shrinkWrap: true,
      itemCount: 4,
      itemBuilder: (context, index) {
        return const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: DocumentCardSkeleton(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_isAuthenticated) {
      return Scaffold(
        backgroundColor: AppColors.surface,
        appBar: AppBar(title: Text('vault.title'.tr())),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 64, color: AppColors.textDisabled),
              const SizedBox(height: 16),
              Text("Vault Locked", style: AppTextStyles.heading),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: _authenticate,
                child: const Text("Unlock with Biometrics"),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text('vault.title'.tr(), style: AppTextStyles.title),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isUploading ? null : _pickAndUpload,
        backgroundColor: AppColors.primary,
        elevation: 2,
        icon: _isUploading 
          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
          : const Icon(Icons.add_moderator, color: Colors.white),
        label: Text(
          _isUploading ? "Securing..." : 'vault.secure_file'.tr(),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, letterSpacing: 0.5),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _fetchDocuments,
        color: AppColors.primary,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedListItem(
                      index: 0,
                      child: Text('vault.subtitle'.tr(), style: AppTextStyles.body),
                    ),
                    const SizedBox(height: 24),
                    AnimatedListItem(
                      index: 1,
                      child: SizedBox(
                        height: 36,
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _filters.length,
                          itemBuilder: (context, index) {
                            final filter = _filters[index];
                            final isSelected = filter == _selectedFilter;
                            return Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(filter),
                                selected: isSelected,
                                onSelected: (_) => _applyFilter(filter),
                                backgroundColor: AppColors.bgWhite,
                                selectedColor: AppColors.surfaceAlt,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: BorderSide(
                                    color: isSelected ? AppColors.primary : AppColors.border,
                                  ),
                                ),
                                labelStyle: TextStyle(
                                  color: isSelected ? AppColors.primary : AppColors.textSecondary,
                                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                ),
                                showCheckmark: false,
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            if (_isLoading)
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverToBoxAdapter(child: _buildLoadingSkeleton()),
              )
            else if (_filteredDocuments.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: AnimatedListItem(
                    index: 2,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.shield_outlined, size: 72, color: AppColors.border),
                        const SizedBox(height: 16),
                        Text('vault.empty_title'.tr(), style: AppTextStyles.heading),
                        const SizedBox(height: 8),
                        Text('vault.empty_subtitle'.tr(), style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final doc = _filteredDocuments[index];
                      final compliance = (doc['compliance_records'] as List?)?.firstOrNull;
                      
                      final String fileName = doc['file_name'] ?? 'Unknown';
                      final String docId = doc['id'];
                      final String riskLevel = compliance?['risk_level'] ?? 'UNKNOWN';
                      final String? expiryRaw = compliance?['expiry_date'];
                      
                      String expiryText = "No expiry detected";
                      if (expiryRaw != null) {
                        final dt = DateTime.parse(expiryRaw);
                        expiryText = "Exp: ${dt.day}/${dt.month}/${dt.year}";
                      }

                      return AnimatedListItem(
                        index: index + 2,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: AppColors.bgWhite,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(color: AppColors.shadow.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4)),
                            ],
                            border: Border.all(color: AppColors.borderLight),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Dismissible(
                              key: Key(docId),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                color: AppColors.riskHigh,
                                child: const Icon(Icons.delete_outline, color: Colors.white),
                              ),
                              confirmDismiss: (direction) async {
                                return await showDialog(
                                  context: context,
                                  builder: (context) => AlertDialog(
                                    backgroundColor: AppColors.bgWhite,
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                    title: Text('vault.delete_title'.tr(), style: AppTextStyles.heading),
                                    content: Text('vault.delete_desc'.tr(), style: AppTextStyles.body),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.pop(context, false),
                                        child: Text("Cancel", style: TextStyle(color: AppColors.textSecondary)),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.riskHigh, foregroundColor: Colors.white),
                                        onPressed: () => Navigator.pop(context, true),
                                        child: const Text("Delete"),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              onDismissed: (_) => _deleteDocument(docId, fileName),
                              child: InkWell(
                                onTap: () => _showShareSheet(docId, fileName),
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: AppColors.surfaceAlt,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: const Icon(Icons.description_outlined, color: AppColors.primary, size: 24),
                                      ),
                                      const SizedBox(width: 16),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              fileName.replaceAll('.enc', ''),
                                              style: AppTextStyles.subheading,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                const Icon(Icons.lock, size: 12, color: AppColors.riskLow),
                                                const SizedBox(width: 4),
                                                const Text("AES-256", style: TextStyle(fontSize: 12, color: AppColors.riskLow, fontWeight: FontWeight.w600)),
                                                const SizedBox(width: 12),
                                                const Icon(Icons.event, size: 12, color: AppColors.textDisabled),
                                                const SizedBox(width: 4),
                                                Text(expiryText, style: AppTextStyles.caption),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      RiskBadge(level: riskLevel),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: _filteredDocuments.length,
                  ),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)), // Bottom padding
          ],
        ),
      ),
    );
  }
}