// lib/features/famille/presentation/widgets/constante_famille_card.dart

import 'package:flutter/material.dart';
import '../../data/models/famille_dashboard_models.dart';

class ConstanteFamilleCard extends StatelessWidget {
  final ConstanteSuiviModel constante;

  const ConstanteFamilleCard({super.key, required this.constante});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: constante.couleurStatut.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: constante.couleurStatut.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(constante.icone, color: constante.couleurStatut, size: 14),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: constante.couleurStatut,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${constante.valeur} ${constante.unite}',
                style: TextStyle(
                  color: constante.couleurStatut,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                constante.label,
                style: const TextStyle(color: Colors.grey, fontSize: 9),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
