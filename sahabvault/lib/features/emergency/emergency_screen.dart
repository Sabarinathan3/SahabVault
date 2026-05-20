import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/services/emergency_mode_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/risk_badge.dart';
import '../../shared/widgets/animated_list_item.dart';

class EmergencyScreen extends StatefulWidget {
  const EmergencyScreen({super.key});

  @override
  State<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  final EmergencyModeService _service = EmergencyModeService();
  List<Map<String, dynamic>> _cachedDocs = [];
  DateTime? _cachedAt;
  bool _isLoading = true;
  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _loadCache();
  }

  Future<void> _loadCache() async {
    setState(() => _isLoading = true);
    final docs = await _service.getCachedDocuments();
    final cachedAt = await _service.getCachedAt();
    if (mounted) {
      setState(() {
        _cachedDocs = docs;
        _cachedAt = cachedAt;
        _isLoading = false;
      });
    }
  }

  Future<void> _syncNow() async {
    setState(() => _isSyncing = true);
    try {
      await _service.cacheDocumentsLocally();
      await _loadCache();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('emergency.sync_success'.tr()),
            backgroundColor: AppColors.riskLow,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('emergency.sync_failed'.tr(args: [e.toString()]))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSyncing = false);
    }
  }

  String _formatCachedAt(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'emergency.time_now'.tr();
    if (diff.inMinutes < 60) return 'emergency.time_minutes'.tr(args: [diff.inMinutes.toString()]);
    if (diff.inHours < 24) return 'emergency.time_hours'.tr(args: [diff.inHours.toString()]);
    return 'emergency.time_days'.tr(args: [diff.inDays.toString()]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text('emergency.title'.tr(), style: AppTextStyles.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: AppColors.textPrimary, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Banner
          AnimatedListItem(
            index: 0,
            child: Container(
              width: double.infinity,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.riskHigh, Color(0xFFDC2626)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.offline_bolt, color: Colors.white, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'emergency.banner_title'.tr(),
                        style: AppTextStyles.heading.copyWith(color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _cachedAt != null
                        ? 'emergency.last_synced'.tr(args: [_formatCachedAt(_cachedAt!)])
                        : 'emergency.not_synced'.tr(),
                    style: AppTextStyles.caption.copyWith(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSyncing ? null : _syncNow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.riskHigh,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      icon: _isSyncing
                          ? const SizedBox(
                              width: 16, height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.riskHigh),
                            )
                          : const Icon(Icons.sync),
                      label: Text(
                        _isSyncing ? 'emergency.syncing'.tr() : 'emergency.sync_now'.tr(),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Cached documents
          AnimatedListItem(
            index: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Text(
                    'emergency.cached_docs'.tr(),
                    style: AppTextStyles.subheading,
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${_cachedDocs.length}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (_isLoading)
            const Expanded(child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
          else if (_cachedDocs.isEmpty)
            Expanded(
              child: AnimatedListItem(
                index: 2,
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.cloud_off, size: 56, color: AppColors.border),
                      const SizedBox(height: 16),
                      Text(
                        'emergency.empty_title'.tr(),
                        style: AppTextStyles.heading,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'emergency.empty_subtitle'.tr(),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: _cachedDocs.length,
                itemBuilder: (context, index) {
                  final doc = _cachedDocs[index];
                  final risk = doc['risk_level'] as String? ?? 'UNKNOWN';
                  final name = (doc['file_name'] as String? ?? 'Document').replaceAll('.enc', '');
                  final expiryRaw = doc['expiry_date'] as String?;

                  String expiryText = "No expiry";
                  if (expiryRaw != null) {
                    final dt = DateTime.parse(expiryRaw);
                    final days = dt.difference(DateTime.now()).inDays;
                    expiryText = days >= 0 ? "Expires in $days days" : "Expired ${days.abs()}d ago";
                  }

                  return AnimatedListItem(
                    index: index + 2,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(Icons.description_outlined, color: AppColors.primary),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: AppTextStyles.subheading,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    expiryText,
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            RiskBadge(level: risk),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

