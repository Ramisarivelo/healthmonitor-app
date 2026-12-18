import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/recommandation_entity.dart';

class RecommandationStatutChip extends StatelessWidget {
  final String statut;
  final bool dense;

  const RecommandationStatutChip({
    super.key,
    required this.statut,
    this.dense = false,
  });

  Color get _color {
    switch (statut) {
      case RecommandationStatuts.envoyee:
        return Colors.blue;
      case RecommandationStatuts.vue:
        return Colors.purple;
      case RecommandationStatuts.acceptee:
        return AppColors.success;
      case RecommandationStatuts.refusee:
        return AppColors.danger;
      case RecommandationStatuts.realisee:
        return Colors.teal;
      case RecommandationStatuts.expiree:
        return Colors.grey;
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
        RecommandationStatuts.label(statut),
        style: TextStyle(
          fontSize: dense ? 10 : 12,
          fontWeight: FontWeight.w600,
          color: _color,
        ),
      ),
    );
  }
}
