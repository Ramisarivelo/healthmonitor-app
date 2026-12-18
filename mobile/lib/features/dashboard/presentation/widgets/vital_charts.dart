import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

class VitalCharts extends StatelessWidget {
  final Map<String, dynamic> data;

  const VitalCharts({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    // Si pas de données, on affiche un message
    if (data.isEmpty) {
      return const SizedBox();
    }

    // Exemple de données simulées pour le graphique si la structure réelle n'est pas fournie
    final List<double> values = [60, 75, 82, 70, 68, 85, 78];
    const double maxValue = 100;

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
            'Évolution Fréquence Cardiaque',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 150,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: List.generate(values.length, (index) {
                final value = values[index];
                final heightRatio = value / maxValue;
                return Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 24,
                      height: 120 * heightRatio,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'J-${6 - index}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}
