import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class StatsWidget extends StatelessWidget {
  final Map<String, dynamic> statistiques;

  const StatsWidget({super.key, required this.statistiques});

  @override
  Widget build(BuildContext context) {
    if (statistiques.isEmpty) {
      return const SizedBox();
    }

    // Exemple d'extraction des stats (à adapter selon le format réel de l'API)
    final mesuresCount = statistiques['total_mesures'] ?? 0;
    final alertesCount = statistiques['total_alertes'] ?? 0;
    final tendance = statistiques['tendance'] ?? 'stable';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistiques (7 derniers jours)',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _StatItem(
                label: 'Mesures',
                value: mesuresCount.toString(),
                icon: Icons.monitor_heart_rounded,
                color: AppColors.primary,
              ),
              const SizedBox(width: 16),
              _StatItem(
                label: 'Alertes',
                value: alertesCount.toString(),
                icon: Icons.notifications_active_rounded,
                color: alertesCount > 0 ? AppColors.warning : AppColors.success,
              ),
              const SizedBox(width: 16),
              _StatItem(
                label: 'Tendance',
                value: tendance.toString().toUpperCase(),
                icon: Icons.trending_up_rounded,
                color: AppColors.ai,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}
