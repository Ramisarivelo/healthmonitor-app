import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';

/// Carte affichant l'état de santé global du patient.
///
/// CORRECTIF : L'affichage du statut dépendait du score mal parsé.
/// Maintenant, il utilise les nouveaux champs `scoreSante` et `niveauScore`
/// qui sont correctement parsés depuis le backend.
///
/// Le statut est déterminé par priorité :
/// 1. Si `niveauScore` est fourni → utilisation directe
/// 2. Sinon, si `scoreSante` est fourni → calcul basé sur la valeur
/// 3. Sinon → état "Stable" par défaut
class CurrentStatusCard extends StatelessWidget {
  /// Score santé (0-100) calculé par le backend.
  final double? scoreSante;

  /// Niveau du score (ex: "excellent", "bon", "à surveiller", "critique").
  final String? niveauScore;

  const CurrentStatusCard({super.key, this.scoreSante, this.niveauScore});

  @override
  Widget build(BuildContext context) {
    // ─────────────────────────────────────────────────────────────────────────
    // Détermination du statut basé sur le score ou le niveau
    // ─────────────────────────────────────────────────────────────────────────
    final status = _determinerStatus();

    // ─────────────────────────────────────────────────────────────────────────
    // Affichage de la carte
    // ─────────────────────────────────────────────────────────────────────────
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: status.color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: status.color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: status.color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(status.icon, color: status.color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'État de santé global',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      status.label,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: status.color,
                      ),
                    ),
                    if (scoreSante != null) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: status.color.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '${scoreSante!.round()}%',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: status.color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (niveauScore != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Niveau : ${_traduireNiveau(niveauScore!)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────────────────
  // Méthodes privées
  // ─────────────────────────────────────────────────────────────────────────

  /// Détermine le statut à partir du score ou du niveau.
  _StatusInfo _determinerStatus() {
    // Valeurs par défaut
    String label = 'Stable';
    Color color = AppColors.success;
    IconData icon = Icons.check_circle_outline_rounded;

    // Priorité 1 : Utiliser le niveau fourni par le backend
    if (niveauScore != null && niveauScore!.isNotEmpty) {
      final niveau = niveauScore!.toLowerCase();
      switch (niveau) {
        case 'critique':
        case 'critical':
          label = 'Critique';
          color = AppColors.danger;
          icon = Icons.error_outline_rounded;
          break;
        case 'à surveiller':
        case 'a_surveiller':
        case 'warning':
          label = 'À surveiller';
          color = AppColors.warning;
          icon = Icons.warning_amber_rounded;
          break;
        case 'bon':
        case 'good':
          label = 'Bon';
          color = AppColors.success;
          icon = Icons.check_circle_outline_rounded;
          break;
        case 'excellent':
          label = 'Excellent';
          color = AppColors.success;
          icon = Icons.check_circle_outline_rounded;
          break;
        case 'moyen':
        case 'average':
          label = 'Moyen';
          color = AppColors.warning;
          icon = Icons.warning_amber_rounded;
          break;
        case 'faible':
        case 'poor':
          label = 'Faible';
          color = AppColors.danger;
          icon = Icons.error_outline_rounded;
          break;
        default:
          // Si le niveau n'est pas reconnu, essayer de le traduire
          final traduit = _traduireNiveau(niveau);
          if (traduit != niveau) {
            label = traduit;
            color = AppColors.success;
            icon = Icons.check_circle_outline_rounded;
          } else {
            // Si non traduit, utiliser le score si disponible
            final scoreStatus = _determinerStatutParScore(scoreSante);
            if (scoreStatus != null) {
              return scoreStatus;
            }
          }
      }
    }
    // Priorité 2 : Calculer le statut à partir du score
    else if (scoreSante != null) {
      final scoreStatus = _determinerStatutParScore(scoreSante);
      if (scoreStatus != null) {
        return scoreStatus;
      }
    }

    return _StatusInfo(label: label, color: color, icon: icon);
  }

  /// Détermine le statut à partir du score santé.
  _StatusInfo? _determinerStatutParScore(double? score) {
    if (score == null) return null;

    if (score < 40) {
      return const _StatusInfo(
        label: 'Critique',
        color: AppColors.danger,
        icon: Icons.error_outline_rounded,
      );
    } else if (score < 60) {
      return const _StatusInfo(
        label: 'À surveiller',
        color: AppColors.warning,
        icon: Icons.warning_amber_rounded,
      );
    } else if (score < 80) {
      return const _StatusInfo(
        label: 'Bon',
        color: AppColors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    } else {
      return const _StatusInfo(
        label: 'Excellent',
        color: AppColors.success,
        icon: Icons.check_circle_outline_rounded,
      );
    }
  }

  /// Traduit le niveau du backend en français.
  String _traduireNiveau(String niveau) {
    const traductions = {
      'excellent': 'Excellent',
      'bon': 'Bon',
      'moyen': 'Moyen',
      'faible': 'Faible',
      'critique': 'Critique',
      'à surveiller': 'À surveiller',
      'a_surveiller': 'À surveiller',
      'warning': 'À surveiller',
      'good': 'Bon',
      'average': 'Moyen',
      'poor': 'Faible',
      'critical': 'Critique',
    };
    return traductions[niveau.toLowerCase()] ?? niveau;
  }
}

/// Structure interne pour les informations de statut.
class _StatusInfo {
  final String label;
  final Color color;
  final IconData icon;

  const _StatusInfo({
    required this.label,
    required this.color,
    required this.icon,
  });
}
