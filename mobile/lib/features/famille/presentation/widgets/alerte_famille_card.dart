// lib/features/famille/presentation/widgets/alerte_famille_card.dart

import 'package:flutter/material.dart';
import '../../data/models/famille_dashboard_models.dart';

class AlerteFamilleCard extends StatelessWidget {
  final AlerteFamilleModel alerte;
  final VoidCallback? onTap;

  const AlerteFamilleCard({super.key, required this.alerte, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: alerte.vue
            ? Colors.white
            : alerte.couleur.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: alerte.vue
              ? Colors.grey.withValues(alpha: 0.2)
              : alerte.couleur.withValues(alpha: 0.35),
          width: alerte.vue ? 1 : 1.5,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: alerte.couleur.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(alerte.icone, color: alerte.couleur, size: 18),
              ),
              const SizedBox(width: 12),
              // Contenu
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            alerte.patientNom,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: alerte.vue
                                  ? Colors.grey[700]
                                  : Colors.black87,
                            ),
                          ),
                        ),
                        if (!alerte.vue)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: alerte.couleur,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      alerte.message,
                      style: TextStyle(
                        fontSize: 12,
                        color: alerte.vue ? Colors.grey : Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      alerte.tempsRelatif,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
