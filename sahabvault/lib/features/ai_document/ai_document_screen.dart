import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';

/// Placeholder for future AI Document Intelligence features.
/// This screen will eventually show auto-extracted data and smart insights.
class AiDocumentScreen extends StatelessWidget {
  const AiDocumentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: const Text("AI Intelligence"),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.psychology_outlined, size: 80, color: AppColors.primary),
              const SizedBox(height: 24),
              Text(
                "Coming Soon: AI Intelligence",
                style: AppTextStyles.heading,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              Text(
                "We are building advanced AI models to automatically detect, extract, and verify your UAE documents.",
                style: AppTextStyles.body,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              _buildFeatureItem(Icons.auto_awesome, "Auto Document Detection"),
              _buildFeatureItem(Icons.badge, "Instant Data Extraction"),
              _buildFeatureItem(Icons.verified_user, "Real-time Verification"),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureItem(IconData icon, String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 20),
          const SizedBox(width: 12),
          Text(label, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
