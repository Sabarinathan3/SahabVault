import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../core/services/database_service.dart';
import '../../core/services/emergency_mode_service.dart';
import '../../core/services/notification_service.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/risk_badge.dart';
import '../../shared/widgets/section_header.dart';
import '../../shared/widgets/skeleton_loader.dart';
import '../../shared/widgets/animated_list_item.dart';
import '../emergency/emergency_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseService _dbService = DatabaseService();
  // ignore: unused_field
  final EmergencyModeService _emergencyService = EmergencyModeService();
  List<Map<String, dynamic>> _records = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRecords();
  }

  Future<void> _fetchRecords() async {
    setState(() => _isLoading = true);
    try {
      final records = await _dbService.getComplianceRecords();
      setState(() => _records = records);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load dashboard: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _triggerExpiryAlerts() async {
    try {
      await NotificationService().checkAndSendExpiryAlerts();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("${"dashboard.alerts".tr()} sent"),
            backgroundColor: AppColors.riskLow,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Notification error: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text('dashboard.title'.tr(), style: AppTextStyles.title),
        actions: [
          IconButton(
            tooltip: 'dashboard.alerts'.tr(),
            icon: const Icon(Icons.notifications_outlined, color: AppColors.primary),
            onPressed: _triggerExpiryAlerts,
          ),
          IconButton(
            tooltip: 'dashboard.emergency'.tr(),
            icon: const Icon(Icons.offline_bolt_outlined, color: AppColors.riskHigh),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const EmergencyScreen()),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _fetchRecords,
        color: AppColors.primary,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          children: [
            AnimatedListItem(
              index: 0,
              child: SectionHeader(
                title: 'dashboard.vault_health'.tr(),
                subtitle: 'dashboard.risk_overview'.tr(),
              ),
            ),
            const SizedBox(height: 16),

            if (_isLoading)
              const AnimatedListItem(index: 1, child: DocumentCardSkeleton())
            else if (_records.isEmpty)
              AnimatedListItem(
                index: 1,
                child: AppCard(
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        "vault.empty_subtitle".tr(),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall,
                      ),
                    ),
                  ),
                ),
              )
            else
              ..._records.asMap().entries.map((entry) {
                final index = entry.key;
                final record = entry.value;
                final riskLevel = record['risk_level'] as String? ?? 'UNKNOWN';
                
                final expiryDateRaw = record['expiry_date'] as String?;
                final docName = record['documents'] != null ? record['documents']['file_name'] : 'Unknown Document';

                return AnimatedListItem(
                  index: index + 1,
                  child: AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(Icons.description_outlined, color: AppColors.primary),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    docName,
                                    style: AppTextStyles.heading,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      const Icon(Icons.lock_outline, size: 14, color: AppColors.textDisabled),
                                      const SizedBox(width: 4),
                                      Text('dashboard.secure_storage'.tr(), style: AppTextStyles.caption),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            RiskBadge(level: riskLevel, large: true),
                          ],
                        ),
                        if (expiryDateRaw != null) ...[
                          const SizedBox(height: 16),
                          const Divider(),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              const Icon(Icons.event_outlined, size: 18, color: AppColors.textDisabled),
                              const SizedBox(width: 8),
                              Text(
                                "${'dashboard.upcoming_expiry'.tr()}: ",
                                style: AppTextStyles.label,
                              ),
                              Text(
                                "${DateTime.parse(expiryDateRaw).day}/${DateTime.parse(expiryDateRaw).month}/${DateTime.parse(expiryDateRaw).year}",
                                style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
