import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/recommandation_entity.dart';

class RecommandationPrioriteChip extends StatelessWidget {
  final String priorite;
  final bool dense;

  const RecommandationPrioriteChip({
    super.key,
    required this.priorite,
    this.dense = false,
  });

  Color get _color {
    switch (priorite) {
      case RecommandationPriorites.basse:
        return Colors.grey;
      case RecommandationPriorites.normale:
        return Colors.blue;
      case RecommandationPriorites.haute:
        return AppColors.warning;
      case RecommandationPriorites.urgente:
        return AppColors.danger;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 6 : 10,
        vertical: dense ? 2 : 4,
      ),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Text(
        RecommandationPriorites.label(priorite),
        style: TextStyle(
          fontSize: dense ? 10 : 12,
          fontWeight: FontWeight.w600,
          color: _color,
        ),
      ),
    );
  }
}
