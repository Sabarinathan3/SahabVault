import 'package:flutter/material.dart';
import 'package:sahabvault/core/theme/app_colors.dart';
// ignore: duplicate_import
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

class RiskBadge extends StatelessWidget {
  final String level;
  final bool large;
  const RiskBadge({super.key, required this.level, this.large = false});

  @override
  Widget build(BuildContext context) {
    final color = AppColors.riskColor(level);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 12 : 8,
        vertical: large ? 6 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        level.toUpperCase(),
        style: AppTextStyles.badge.copyWith(color: color),
      ),
    );
  }
}
