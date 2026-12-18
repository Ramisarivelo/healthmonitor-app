import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../domain/entities/recommandation_entity.dart';
import '../../domain/usecases/update_recommandation_status_usecase.dart';
import '../bloc/recommandation_bloc.dart';
import '../bloc/recommandation_event.dart';
import '../bloc/recommandation_state.dart';
import '../widgets/recommandation_statut_chip.dart';
import '../widgets/recommandation_priorite_chip.dart';
import 'recommandation_form_page.dart';

class RecommandationDetailPage extends StatefulWidget {
  final String id;
  final bool isMedecin;

  const RecommandationDetailPage({
    super.key,
    required this.id,
    this.isMedecin = false,
  });

  @override
  State<RecommandationDetailPage> createState() =>
      _RecommandationDetailPageState();
}

class _RecommandationDetailPageState extends State<RecommandationDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<RecommandationBloc>().add(LoadRecommandationDetail(widget.id));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Détail de la recommandation',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          BlocBuilder<RecommandationBloc, RecommandationState>(
            builder: (context, state) {
              if (state is RecommandationDetailLoaded) {
                final reco = state.recommandation;
                if (reco.estActive && widget.isMedecin) {
                  return IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: AppColors.primary,
                    ),
                    onPressed: () => _navigateToForm(context, reco),
                  );
                }
                return const SizedBox.shrink();
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocConsumer<RecommandationBloc, RecommandationState>(
        listener: (context, state) {
          if (state is RecommandationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
            context.read<RecommandationBloc>().add(
              LoadRecommandationDetail(widget.id),
            );
          } else if (state is RecommandationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is RecommandationLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is RecommandationDetailLoaded) {
            final reco = state.recommandation;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── En-tête ────────────────────────────────────────────────
                  _buildHeader(reco),
                  const SizedBox(height: 20),

                  // ── Contenu ──────────────────────────────────────────────────
                  _DetailCard(
                    title: 'Description',
                    icon: Icons.description_outlined,
                    child: Text(
                      reco.description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Informations ─────────────────────────────────────────────
                  _DetailCard(
                    title: 'Informations',
                    icon: Icons.info_outline,
                    child: Column(
                      children: [
                        _InfoRow(
                          label: 'Type',
                          value: reco.typeLabel,
                          icon: Icons.label_outline,
                        ),
                        _InfoRow(
                          label: 'Priorité',
                          value: reco.prioriteLabel,
                          icon: Icons.priority_high_outlined,
                          color: _prioriteColor(reco.priorite),
                        ),
                        _InfoRow(
                          label: 'Statut',
                          value: reco.statutLabel,
                          icon: Icons.flag_outlined,
                          color: _statutColor(reco.statut),
                        ),
                        if (reco.dateRecommandation != null)
                          _InfoRow(
                            label: 'Date de recommandation',
                            value: _formatDate(reco.dateRecommandation!),
                            icon: Icons.calendar_today_outlined,
                          ),
                        if (reco.dateEcheance != null)
                          _InfoRow(
                            label: 'Date d\'échéance',
                            value: _formatDate(reco.dateEcheance!),
                            icon: Icons.timer_outlined,
                            color: reco.estExpiree ? AppColors.danger : null,
                          ),
                        if (reco.joursRestants != null && !reco.estExpiree)
                          _InfoRow(
                            label: 'Jours restants',
                            value: '${reco.joursRestants} jour(s)',
                            icon: Icons.hourglass_bottom_outlined,
                            color: AppColors.primary,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ── Médecin / Patient ──────────────────────────────────────
                  if (reco.medecin != null)
                    _DetailCard(
                      title: 'Médecin prescripteur',
                      icon: Icons.medical_services_outlined,
                      child: _PersonTile(
                        nom: reco.medecin!.nomComplet,
                        email: reco.medecin!.email,
                      ),
                    ),
                  if (reco.patient != null && reco.medecin == null)
                    _DetailCard(
                      title: 'Patient concerné',
                      icon: Icons.person_outline,
                      child: _PersonTile(
                        nom: reco.patient!.nomComplet,
                        email: reco.patient!.email,
                      ),
                    ),
                  const SizedBox(height: 16),

                  // ── Notes ────────────────────────────────────────────────────
                  if (reco.notes != null && reco.notes!.isNotEmpty)
                    _DetailCard(
                      title: 'Notes',
                      icon: Icons.note_outlined,
                      child: Text(
                        reco.notes!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  if (reco.motifRefus != null && reco.motifRefus!.isNotEmpty)
                    _DetailCard(
                      title: 'Motif du refus',
                      icon: Icons.cancel_outlined,
                      child: Text(
                        reco.motifRefus!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.danger,
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),

                  // ── Actions ──────────────────────────────────────────────────
                  _buildActions(context, reco),
                  const SizedBox(height: 32),
                ],
              ),
            );
          }

          return const Center(child: Text('Aucune donnée disponible.'));
        },
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader(RecommandationEntity reco) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: reco.estUrgente
              ? [AppColors.danger, AppColors.danger.withValues(alpha: 0.8)]
              : [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: (reco.estUrgente ? AppColors.danger : AppColors.primary)
                .withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  reco.titre,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                ),
              ),
              if (reco.estUrgente)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'URGENT',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              RecommandationStatutChip(statut: reco.statut),
              RecommandationPrioriteChip(priorite: reco.priorite),
            ],
          ),
        ],
      ),
    );
  }

  // ── Actions ──────────────────────────────────────────────────────────────────

  Widget _buildActions(BuildContext context, RecommandationEntity reco) {
    final transitions = reco.transitionsAutorisees;

    if (transitions.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Center(
          child: Text(
            'Cette recommandation est dans un état final.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final isPatient = !widget.isMedecin;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actions disponibles',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: transitions.map((action) {
            return _ActionButton(
              label: _actionLabel(action),
              icon: _actionIcon(action),
              color: _actionColor(action),
              onTap: () => _handleAction(context, reco.id, action),
              disabled: isPatient && action == 'realiser',
            );
          }).toList(),
        ),
      ],
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _actionLabel(String action) {
    switch (action) {
      case 'vue':
        return 'Marquer vue';
      case 'acceptee':
        return 'Accepter';
      case 'refusee':
        return 'Refuser';
      case 'realisee':
        return 'Réalisée';
      default:
        return action;
    }
  }

  IconData _actionIcon(String action) {
    switch (action) {
      case 'vue':
        return Icons.visibility_outlined;
      case 'acceptee':
        return Icons.check_circle_outline;
      case 'refusee':
        return Icons.cancel_outlined;
      case 'realisee':
        return Icons.done_all_outlined;
      default:
        return Icons.arrow_forward_outlined;
    }
  }

  Color _actionColor(String action) {
    switch (action) {
      case 'vue':
        return Colors.purple;
      case 'acceptee':
        return AppColors.success;
      case 'refusee':
        return AppColors.danger;
      case 'realisee':
        return Colors.teal;
      default:
        return AppColors.primary;
    }
  }

  void _handleAction(BuildContext context, String id, String action) {
    final bloc = context.read<RecommandationBloc>();

    if (action == 'refusee') {
      _showRefusDialog(context, (motif) {
        bloc.add(
          ChangeRecommandationStatus(
            id: id,
            action: RecommandationStatusAction.refuser,
            motif: motif,
          ),
        );
      });
      return;
    }

    if (action == 'acceptee') {
      bloc.add(
        ChangeRecommandationStatus(
          id: id,
          action: RecommandationStatusAction.accepter,
        ),
      );
      return;
    }

    if (action == 'vue') {
      bloc.add(
        ChangeRecommandationStatus(
          id: id,
          action: RecommandationStatusAction.vue,
        ),
      );
      return;
    }

    if (action == 'realisee') {
      bloc.add(
        ChangeRecommandationStatus(
          id: id,
          action: RecommandationStatusAction.realiser,
        ),
      );
      return;
    }
  }

  void _showRefusDialog(BuildContext context, void Function(String) onConfirm) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Motif du refus'),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Expliquez pourquoi vous refusez cette recommandation…',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm(
                controller.text.trim().isEmpty
                    ? 'Non précisé'
                    : controller.text.trim(),
              );
            },
            child: const Text('Confirmer le refus'),
          ),
        ],
      ),
    );
  }

  void _navigateToForm(BuildContext context, RecommandationEntity reco) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<RecommandationBloc>(),
          child: RecommandationFormPage(
            recommandation: reco,
            isMedecin: widget.isMedecin,
          ),
        ),
      ),
    ).then((_) {
      if (!context.mounted) return;
      context.read<RecommandationBloc>().add(
        LoadRecommandationDetail(widget.id),
      );
    });
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  Color _prioriteColor(String priorite) {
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

  Color _statutColor(String statut) {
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
}

// ── Widgets internes ────────────────────────────────────────────────────────────

class _DetailCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;

  const _DetailCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: AppColors.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.textPrimary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: c,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

class _PersonTile extends StatelessWidget {
  final String nom;
  final String email;

  const _PersonTile({required this.nom, required this.email});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const CircleAvatar(
          radius: 20,
          backgroundColor: AppColors.primaryContainer,
          child: Icon(Icons.person_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                nom,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                email,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool disabled;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.disabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: disabled ? null : onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        disabledBackgroundColor: color.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      ),
    );
  }
}
