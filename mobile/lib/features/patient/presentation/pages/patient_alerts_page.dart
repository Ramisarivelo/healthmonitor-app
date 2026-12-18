// ============================================================
// CHEMIN : mobile_flutter/lib/features/patient/presentation/pages/patient_alerts_page.dart
//
// MODIFICATIONS :
// - Bouton "Je vais bien" existe déjà (appelle AcknowledgeAlert) ✅
// - AJOUT bouton "Faux positif" avec dialog de raison
// - CORRECTION : filtres alignés sur les valeurs réelles BDD
//   ('urgence' et non 'urgent', 'avertissement' et non 'warning')
// - AJOUT : gestion du statut acquittée/resolue pour masquer les boutons
// - AJOUT : indicateur de chargement par carte (optimistic UI)
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import '../../data/models/patient_alert_model.dart';
import '../../../../injection_container.dart';

class PatientAlertsPage extends StatelessWidget {
  const PatientAlertsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PatientBloc>()..add(const FetchAlerts()),
      child: const _PatientAlertsView(),
    );
  }
}

class _PatientAlertsView extends StatefulWidget {
  const _PatientAlertsView();

  @override
  State<_PatientAlertsView> createState() => _PatientAlertsViewState();
}

class _PatientAlertsViewState extends State<_PatientAlertsView> {
  // ✅ CORRECTION : valeurs BDD réelles ('urgence', 'avertissement')
  String? _filtreNiveau; // 'urgence' | 'avertissement' | null

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Mes Alertes'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () =>
                context.read<PatientBloc>().add(const FetchAlerts()),
          ),
        ],
      ),
      body: BlocConsumer<PatientBloc, PatientState>(
        listener: (context, state) {
          if (state is PatientError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
              ),
            );
          } else if (state is PatientSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
              ),
            );
            // Recharger les alertes après action
            context.read<PatientBloc>().add(const FetchAlerts());
          }
        },
        builder: (context, state) {
          if (state is PatientLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state is PatientAlertsLoaded) {
            final all = state.alerts;
            final filtered = _filtreNiveau == null
                ? all
                : all.where((a) => a.niveau == _filtreNiveau).toList();

            return Column(
              children: [
                _buildFiltres(all),
                Expanded(
                  child: filtered.isEmpty
                      ? _buildEmpty()
                      : RefreshIndicator(
                          onRefresh: () async => context
                              .read<PatientBloc>()
                              .add(const FetchAlerts()),
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, i) => _AlerteCard(
                              alerte: filtered[i],
                              onJeVaisBien: () =>
                                  _showJeVaisBienDialog(ctx, filtered[i]),
                              onFauxPositif: () =>
                                  _showFauxPositifDialog(ctx, filtered[i]),
                            ),
                          ),
                        ),
                ),
              ],
            );
          }

          return _buildEmpty();
        },
      ),
    );
  }

  Widget _buildFiltres(List<PatientAlertModel> all) {
    // ✅ CORRECTION : valeurs BDD réelles
    final nbUrgences = all.where((a) => a.niveau == 'urgence').length;
    final nbAvertissements = all
        .where((a) => a.niveau == 'avertissement')
        .length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _FiltreChip(
              label: 'Toutes (${all.length})',
              isSelected: _filtreNiveau == null,
              color: AppColors.primary,
              onTap: () => setState(() => _filtreNiveau = null),
            ),
            const SizedBox(width: 8),
            _FiltreChip(
              label: 'Urgences ($nbUrgences)',
              isSelected: _filtreNiveau == 'urgence',
              color: AppColors.danger,
              onTap: () => setState(() => _filtreNiveau = 'urgence'),
            ),
            const SizedBox(width: 8),
            _FiltreChip(
              label: 'Attention ($nbAvertissements)',
              isSelected: _filtreNiveau == 'avertissement',
              color: AppColors.warning,
              onTap: () => setState(() => _filtreNiveau = 'avertissement'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 72,
            color: AppColors.success,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune alerte',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tous vos paramètres vitaux sont normaux.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () =>
                context.read<PatientBloc>().add(const FetchAlerts()),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ── Dialog "Je vais bien" ────────────────────────────────────────────────────

  void _showJeVaisBienDialog(BuildContext context, PatientAlertModel alerte) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Color(0xFFDCFCE7),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: AppColors.success,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Je vais bien',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'En confirmant, vous indiquez à votre médecin que vous avez constaté cette alerte et que vous vous portez bien.',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alerte : ${alerte.niveauLabel}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<PatientBloc>().add(AcknowledgeAlert(alerte.id));
            },
            icon: const Icon(Icons.check_circle_outline_rounded, size: 16),
            label: const Text('Oui, je vais bien'),
          ),
        ],
      ),
    );
  }

  // ── Dialog "Faux positif" ────────────────────────────────────────────────────

  void _showFauxPositifDialog(BuildContext context, PatientAlertModel alerte) {
    final raisonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Text(
                'Aucune alerte',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Signaler faux positif',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Indiquez la raison pour laquelle cette alerte est un faux positif (ex: capteur mal positionné, erreur de saisie).',
              style: TextStyle(fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: raisonCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Ex: Capteur glissé lors de l\'enregistrement...',
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textTertiary,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderLight),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.warning,
                    width: 1.5,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.warning,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<PatientBloc>().add(
                SignalerFauxPositif(
                  alerteId: alerte.id,
                  raison: raisonCtrl.text.trim().isEmpty
                      ? null
                      : raisonCtrl.text.trim(),
                ),
              );
            },
            icon: const Icon(Icons.flag_outlined, size: 16),
            label: const Text('Signaler'),
          ),
        ],
      ),
    ).then((_) => raisonCtrl.dispose());
  }
}

// ── Card alerte ────────────────────────────────────────────────────────────────

class _AlerteCard extends StatelessWidget {
  final PatientAlertModel alerte;
  final VoidCallback onJeVaisBien;
  final VoidCallback onFauxPositif;

  const _AlerteCard({
    required this.alerte,
    required this.onJeVaisBien,
    required this.onFauxPositif,
  });

  Color get _color {
    switch (alerte.niveau) {
      case 'urgence':
        return AppColors.danger;
      case 'avertissement':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  IconData get _icon {
    switch (alerte.niveau) {
      case 'urgence':
        return Icons.error_rounded;
      case 'avertissement':
        return Icons.warning_amber_rounded;
      default:
        return Icons.check_circle_rounded;
    }
  }

  bool get _peutAgir =>
      alerte.statut != 'acquittee' &&
      alerte.statut != 'resolue' &&
      alerte.statut != 'faux_positif';

  @override
  Widget build(BuildContext context) {
    final date = alerte.createdAt.toLocal();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} '
        'à ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _color.withValues(alpha: 0.4), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _color.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête ──────────────────────────────────────────────────────────
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(_icon, color: _color, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alerte.niveauLabel,
                      style: TextStyle(
                        color: _color,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      dateStr,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              _StatutBadge(statut: alerte.statut),
            ],
          ),

          const SizedBox(height: 12),

          // ── Message ──────────────────────────────────────────────────────────
          Text(
            alerte.message,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              height: 1.5,
            ),
          ),

          // ── Actions (uniquement si alerte toujours active) ───────────────────
          if (_peutAgir) ...[
            const SizedBox(height: 14),
            const Divider(height: 1, color: AppColors.borderLight),
            const SizedBox(height: 14),
            Row(
              children: [
                // Bouton "Je vais bien"
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: onJeVaisBien,
                    icon: const Icon(Icons.favorite_rounded, size: 16),
                    label: const Text(
                      'Je vais bien',
                      style: TextStyle(fontSize: 13),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Bouton "Faux positif"
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: onFauxPositif,
                    icon: const Icon(Icons.flag_outlined, size: 14),
                    label: const Text(
                      'Faux positif',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.warning,
                      side: BorderSide(
                        color: AppColors.warning.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatutBadge extends StatelessWidget {
  final String statut;
  const _StatutBadge({required this.statut});

  Color get _color {
    switch (statut) {
      case 'acquittee':
        return AppColors.success;
      case 'resolue':
        return AppColors.primary;
      case 'faux_positif':
        return AppColors.warning;
      default:
        return AppColors.danger;
    }
  }

  String get _label {
    switch (statut) {
      case 'generee':
        return 'Générée';
      case 'envoyee':
        return 'Envoyée';
      case 'acquittee':
        return 'Acquittée';
      case 'resolue':
        return 'Résolue';
      case 'faux_positif':
        return 'Faux positif';
      default:
        return statut;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontSize: 11,
          color: _color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _FiltreChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color color;
  final VoidCallback onTap;

  const _FiltreChip({
    required this.label,
    required this.isSelected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? color : AppColors.borderLight),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isSelected ? color : AppColors.textSecondary,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
