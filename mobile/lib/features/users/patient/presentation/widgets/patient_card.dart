import 'package:flutter/material.dart';
import '../../data/models/patient_model.dart';

const _kPrimary = Color(0xFF2D9CDB);
const _kSuccess = Color(0xFF27AE60);
const _kDanger = Color(0xFFEF4444);
const _kWarning = Color(0xFFF59E0B);
const _kTextPrimary = Color(0xFF1F2937);
const _kBorderColor = Color(0xFFE5E7EB);

class PatientCard extends StatelessWidget {
  final PatientModel patient;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleStatut;
  final VoidCallback onViewDetail;
  final VoidCallback onAffecter;

  const PatientCard({
    super.key,
    required this.patient,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleStatut,
    required this.onViewDetail,
    required this.onAffecter,
  });

  @override
  Widget build(BuildContext context) {
    final isActif = patient.estActif;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _kBorderColor, width: 1),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 8, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _PatientAvatar(
                  initials: '${patient.prenom[0]}${patient.nom[0]}'
                      .toUpperCase(),
                  isActif: isActif,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              patient.nomComplet,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: _kTextPrimary,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          _StatutBadge(isActif: isActif),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.email_outlined,
                            size: 13,
                            color: Color(0xFF9CA3AF),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              patient.email,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (patient.telephone != null &&
                          patient.telephone!.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 13,
                              color: Color(0xFF9CA3AF),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              patient.telephone!,
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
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

          // Info famille
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: _kPrimary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.family_restroom, size: 15, color: _kPrimary),
                const SizedBox(width: 6),
                Text(
                  patient.familleId != null
                      ? 'Affecté à une famille'
                      : 'Non affecté',
                  style: const TextStyle(
                    fontSize: 12,
                    color: _kPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (patient.createdAt != null)
                  Text(
                    'Inscrit ${_formatDate(patient.createdAt!)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
              ],
            ),
          ),

          // Actions
          Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: _kBorderColor)),
            ),
            child: Row(
              children: [
                _ActionButton(
                  icon: Icons.family_restroom_outlined,
                  label: 'Affecter',
                  color: _kPrimary,
                  onTap: onAffecter,
                ),
                _ActionDivider(),
                _ActionButton(
                  icon: Icons.edit_outlined,
                  label: 'Modifier',
                  color: const Color(0xFF6B7280),
                  onTap: onEdit,
                ),
                _ActionDivider(),
                _ActionButton(
                  icon: isActif
                      ? Icons.block_outlined
                      : Icons.check_circle_outline,
                  label: isActif ? 'Désactiver' : 'Activer',
                  color: isActif ? _kWarning : _kSuccess,
                  onTap: onToggleStatut,
                ),
                _ActionDivider(),
                _ActionButton(
                  icon: Icons.delete_outline,
                  label: 'Supprimer',
                  color: _kDanger,
                  onTap: onDelete,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      '',
      'jan',
      'fév',
      'mar',
      'avr',
      'mai',
      'juin',
      'juil',
      'août',
      'sep',
      'oct',
      'nov',
      'déc',
    ];
    return '${months[dt.month]} ${dt.year}';
  }
}

class _PatientAvatar extends StatelessWidget {
  final String initials;
  final bool isActif;

  const _PatientAvatar({required this.initials, required this.isActif});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: _kPrimary.withValues(alpha: 0.15),
          child: Text(
            initials,
            style: const TextStyle(
              color: _kPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          right: 0,
          child: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: isActif ? _kSuccess : const Color(0xFF9CA3AF),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatutBadge extends StatelessWidget {
  final bool isActif;
  const _StatutBadge({required this.isActif});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isActif
            ? _kSuccess.withValues(alpha: 0.1)
            : const Color(0xFF9CA3AF).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isActif ? 'Actif' : 'Inactif',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: isActif ? _kSuccess : const Color(0xFF9CA3AF),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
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
        borderRadius: BorderRadius.circular(0),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(height: 2),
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

class _ActionDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(width: 1, height: 36, color: _kBorderColor);
  }
}

class DeletePatientDialog extends StatelessWidget {
  final PatientModel patient;
  final VoidCallback onConfirm;

  const DeletePatientDialog({
    super.key,
    required this.patient,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _kDanger.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.delete_outline, color: _kDanger, size: 28),
          ),
          const SizedBox(height: 16),
          const Text(
            'Supprimer ce patient ?',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _kTextPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Le compte de ${patient.nomComplet} sera supprimé définitivement. Cette action est irréversible.',
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Annuler',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _kDanger,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  'Supprimer',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class ToggleStatutPatientDialog extends StatelessWidget {
  final PatientModel patient;
  final VoidCallback onConfirm;

  const ToggleStatutPatientDialog({
    super.key,
    required this.patient,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final activer = !patient.estActif;
    final color = activer ? _kSuccess : _kWarning;
    final icon = activer ? Icons.check_circle_outline : Icons.block_outlined;
    final action = activer ? 'Activer' : 'Désactiver';
    final message = activer
        ? 'Le compte de ${patient.nomComplet} sera activé. Il pourra se connecter à nouveau.'
        : 'Le compte de ${patient.nomComplet} sera désactivé. Il ne pourra plus se connecter.';

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 16),
          Text(
            '$action ce patient ?',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: _kTextPrimary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            style: const TextStyle(fontSize: 13, color: Color(0xFF6B7280)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Annuler',
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).pop();
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  action,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
