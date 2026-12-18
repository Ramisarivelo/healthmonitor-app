// ============================================================
// utilisateur_card.dart — Carte utilisateur générique
// Affiche statut, rôle, actions (edit, delete, toggle)
// ============================================================

import 'package:flutter/material.dart';
import '../../data/models/utilisateur_model.dart';
import 'user_widgets.dart';

class UtilisateurCard extends StatelessWidget {
  final UtilisateurModel utilisateur;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatut;
  final VoidCallback? onVoirDetail;
  final VoidCallback? onAffectation; // bouton spécial selon rôle

  const UtilisateurCard({
    super.key,
    required this.utilisateur,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatut,
    this.onVoirDetail,
    this.onAffectation,
  });

  // Couleur selon rôle
  Color get _roleColor {
    switch (utilisateur.role) {
      case 'medecin':
        return const Color(0xFF2563EB);
      case 'famille':
        return const Color(0xFF7C3AED);
      case 'admin':
        return const Color(0xFFDC2626);
      default:
        return kPrimary;
    }
  }

  String get _roleLabel => utilisateur.roleLabel;

  IconData get _roleIcon {
    switch (utilisateur.role) {
      case 'medecin':
        return Icons.medical_services_outlined;
      case 'famille':
        return Icons.family_restroom_outlined;
      case 'admin':
        return Icons.admin_panel_settings_outlined;
      default:
        return Icons.person_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActif = utilisateur.estActif;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isActif ? kBorderGray : kDangerLight,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // ── Ligne principale ────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Row(
              children: [
                // Avatar
                InitialesAvatar(
                  initiales: utilisateur.initiales,
                  radius: 24,
                  bgColor: _roleColor.withValues(alpha: 0.12),
                  textColor: _roleColor,
                ),
                const SizedBox(width: 12),

                // Infos
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              utilisateur.nomComplet,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: kTextPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          StatutBadge(statut: utilisateur.statut),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Icon(_roleIcon, size: 12, color: _roleColor),
                          const SizedBox(width: 4),
                          Text(
                            _roleLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: _roleColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          const Icon(
                            Icons.email_outlined,
                            size: 12,
                            color: kTextSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              utilisateur.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: kTextSecondary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (utilisateur.telephone != null &&
                          utilisateur.telephone!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 12,
                              color: kTextSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              utilisateur.telephone!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: kTextSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Barre d'actions ─────────────────────────────────────────────────
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: kBorderGray, width: 0.5)),
            ),
            child: Row(
              children: [
                // Voir détail
                if (onVoirDetail != null)
                  _ActionBtn(
                    icon: Icons.visibility_outlined,
                    label: 'Détail',
                    color: kPrimary,
                    onTap: onVoirDetail!,
                  ),

                // Affectation (selon rôle)
                if (onAffectation != null)
                  _ActionBtn(
                    icon: Icons.link,
                    label: 'Affecter',
                    color: const Color(0xFF7C3AED),
                    onTap: onAffectation!,
                  ),

                // Modifier
                _ActionBtn(
                  icon: Icons.edit_outlined,
                  label: 'Modifier',
                  color: kWarning,
                  onTap: onEdit,
                ),

                // Toggle statut
                _ActionBtn(
                  icon: isActif
                      ? Icons.block_outlined
                      : Icons.check_circle_outline,
                  label: isActif ? 'Désactiver' : 'Activer',
                  color: isActif ? kDanger : kSuccess,
                  onTap: onToggleStatut,
                ),

                // Supprimer
                _ActionBtn(
                  icon: Icons.delete_outline,
                  label: 'Supprimer',
                  color: kDanger,
                  onTap: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
