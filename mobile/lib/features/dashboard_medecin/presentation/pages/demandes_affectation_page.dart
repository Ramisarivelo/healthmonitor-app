import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/dashboard_medecin_models.dart';
import '../bloc/dashboard_medecin_bloc.dart';
import '../bloc/dashboard_medecin_event.dart';
import '../bloc/dashboard_medecin_state.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  CONSTANTES
// ─────────────────────────────────────────────────────────────────────────────

const Color _teal = Color(0xFF0D9488);
const Color _tealDark = Color(0xFF0F766E);
const Color _tealLight = Color(0xFFCCFBF1);

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE
//  Consomme le BlocProvider<DashboardMedecinBloc> fourni par le parent.
//  Compatible deep link depuis HistoriqueNotificationPage.
// ─────────────────────────────────────────────────────────────────────────────

class DemandesAffectationPage extends StatelessWidget {
  const DemandesAffectationPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Déclencher le chargement au premier build si pas déjà chargé
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<DashboardMedecinBloc>().state;
      if (state is! DemandesAffectationLoaded) {
        context.read<DashboardMedecinBloc>().add(
          const LoadDemandesAffectation(),
        );
      }
    });

    return const _DemandesView();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE INTERNE — TabBar : En attente / Historique
// ─────────────────────────────────────────────────────────────────────────────

class _DemandesView extends StatefulWidget {
  const _DemandesView();

  @override
  State<_DemandesView> createState() => _DemandesViewState();
}

class _DemandesViewState extends State<_DemandesView>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardMedecinBloc, DashboardMedecinState>(
      listener: (ctx, state) {
        if (state is DashboardMedecinSuccess) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(state.message)),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        } else if (state is DashboardMedecinError) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (ctx, state) {
        final isLoading = state is DashboardMedecinLoading;
        List<DemandeAffectation> demandes = [];
        if (state is DemandesAffectationLoaded) {
          demandes = state.demandes;
        }

        final enAttente = demandes
            .where((d) => d.statut == 'en_attente')
            .toList();
        final historique = demandes
            .where((d) => d.statut != 'en_attente')
            .toList();

        return Scaffold(
          backgroundColor: const Color(0xFFF0FDFA),
          appBar: _buildAppBar(enAttente.length),
          body: Column(
            children: [
              // ── Info banner si demandes en attente ─────────────────────
              if (!isLoading && enAttente.isNotEmpty)
                _PendingBanner(nb: enAttente.length),

              // ── Tab bar ────────────────────────────────────────────────
              Container(
                color: _tealDark,
                child: TabBar(
                  controller: _tabCtrl,
                  indicatorColor: Colors.white,
                  indicatorWeight: 3,
                  labelColor: Colors.white,
                  unselectedLabelColor: Colors.white54,
                  labelStyle: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('En attente'),
                          if (enAttente.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _TabBadge(nb: enAttente.length),
                          ],
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text('Historique'),
                          if (historique.isNotEmpty) ...[
                            const SizedBox(width: 6),
                            _TabBadge(
                              nb: historique.length,
                              color: Colors.white38,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // ── Contenu ────────────────────────────────────────────────
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: _teal),
                      )
                    : TabBarView(
                        controller: _tabCtrl,
                        children: [
                          // Onglet En attente
                          _DemandesTab(
                            demandes: enAttente,
                            estEnAttente: true,
                            onAccepter: (d) => _confirmer(ctx, d, true),
                            onRefuser: (d) => _confirmer(ctx, d, false),
                            onRefresh: () => ctx
                                .read<DashboardMedecinBloc>()
                                .add(const LoadDemandesAffectation()),
                          ),

                          // Onglet Historique
                          _DemandesTab(
                            demandes: historique,
                            estEnAttente: false,
                            onAccepter: (_) {},
                            onRefuser: (_) {},
                            onRefresh: () => ctx
                                .read<DashboardMedecinBloc>()
                                .add(const LoadDemandesAffectation()),
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  AppBar _buildAppBar(int nbEnAttente) {
    return AppBar(
      backgroundColor: _tealDark,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Row(
        children: [
          const Text(
            'Demandes d\'affectation',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          if (nbEnAttente > 0) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$nbEnAttente',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => context.read<DashboardMedecinBloc>().add(
            const LoadDemandesAffectation(),
          ),
        ),
      ],
    );
  }

  void _confirmer(BuildContext ctx, DemandeAffectation demande, bool accepter) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: Icon(
          accepter ? Icons.check_circle_rounded : Icons.cancel_rounded,
          color: accepter ? AppColors.success : AppColors.danger,
          size: 40,
        ),
        title: Text(
          accepter ? 'Accepter la demande' : 'Refuser la demande',
          textAlign: TextAlign.center,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _PatientMiniCard(demande: demande),
            const SizedBox(height: 14),
            Text(
              accepter
                  ? '${demande.patientNom} sera ajouté à votre liste de patients et notifié par l\'application.'
                  : 'La demande de ${demande.patientNom} sera refusée. Le patient pourra choisir un autre médecin.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.spaceEvenly,
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogCtx),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: accepter ? AppColors.success : AppColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              ctx.read<DashboardMedecinBloc>().add(
                TraiterDemandeAffectation(
                  patientId: demande.patientId,
                  accepter: accepter,
                ),
              );
            },
            child: Text(accepter ? 'Oui, accepter' : 'Oui, refuser'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ONGLET DE LISTE
// ─────────────────────────────────────────────────────────────────────────────

class _DemandesTab extends StatelessWidget {
  final List<DemandeAffectation> demandes;
  final bool estEnAttente;
  final void Function(DemandeAffectation) onAccepter;
  final void Function(DemandeAffectation) onRefuser;
  final VoidCallback onRefresh;

  const _DemandesTab({
    required this.demandes,
    required this.estEnAttente,
    required this.onAccepter,
    required this.onRefuser,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (demandes.isEmpty) {
      return _EmptyState(estEnAttente: estEnAttente);
    }

    return RefreshIndicator(
      color: _teal,
      onRefresh: () async => onRefresh(),
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: demandes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (ctx, i) => _DemandeCard(
          demande: demandes[i],
          estEnAttente: estEnAttente,
          onAccepter: () => onAccepter(demandes[i]),
          onRefuser: () => onRefuser(demandes[i]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CARD D'UNE DEMANDE
// ─────────────────────────────────────────────────────────────────────────────

class _DemandeCard extends StatelessWidget {
  final DemandeAffectation demande;
  final bool estEnAttente;
  final VoidCallback onAccepter;
  final VoidCallback onRefuser;

  const _DemandeCard({
    required this.demande,
    required this.estEnAttente,
    required this.onAccepter,
    required this.onRefuser,
  });

  Color get _statutColor {
    switch (demande.statut) {
      case 'acceptee':
        return AppColors.success;
      case 'refusee':
        return AppColors.danger;
      default:
        return AppColors.warning;
    }
  }

  String get _statutLabel {
    switch (demande.statut) {
      case 'acceptee':
        return 'Acceptée';
      case 'refusee':
        return 'Refusée';
      default:
        return 'En attente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = demande.dateCreation.toLocal();
    final dateStr =
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}'
        ' à ${d.hour.toString().padLeft(2, '0')}h${d.minute.toString().padLeft(2, '0')}';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: estEnAttente
              ? _teal.withValues(alpha: 0.25)
              : const Color(0xFFE5E7EB),
          width: estEnAttente ? 1.5 : 1,
        ),
        boxShadow: estEnAttente
            ? [
                BoxShadow(
                  color: _teal.withValues(alpha: 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête patient
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: _tealLight,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      demande.patientNom.isNotEmpty
                          ? demande.patientNom[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                        color: _tealDark,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        demande.patientNom,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        demande.patientEmail,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                // Badge statut
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statutColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _statutColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    _statutLabel,
                    style: TextStyle(
                      color: _statutColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Infos complémentaires
            _InfoRow(
              icon: Icons.access_time_rounded,
              text: 'Reçue le $dateStr',
              color: AppColors.textTertiary,
            ),
            if (demande.patientTelephone != null &&
                demande.patientTelephone!.isNotEmpty) ...[
              const SizedBox(height: 4),
              _InfoRow(
                icon: Icons.phone_outlined,
                text: demande.patientTelephone!,
                color: AppColors.textTertiary,
              ),
            ],

            // Actions (uniquement en attente)
            if (estEnAttente) ...[
              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onRefuser,
                      icon: const Icon(Icons.close_rounded, size: 16),
                      label: const Text('Refuser'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.danger,
                        side: BorderSide(
                          color: AppColors.danger.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: onAccepter,
                      icon: const Icon(Icons.check_rounded, size: 16),
                      label: const Text('Accepter'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Historique : juste la date de traitement si dispo
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    demande.statut == 'acceptee'
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    size: 14,
                    color: _statutColor,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    demande.statut == 'acceptee'
                        ? 'Patient accepté — suivi en cours'
                        : 'Demande refusée',
                    style: TextStyle(
                      color: _statutColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  WIDGETS ATOMIQUES
// ─────────────────────────────────────────────────────────────────────────────

class _PendingBanner extends StatelessWidget {
  final int nb;
  const _PendingBanner({required this.nb});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.warningLight,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.notifications_active_rounded,
            color: AppColors.warning,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$nb demande${nb > 1 ? 's' : ''} en attente de votre validation.',
              style: const TextStyle(
                color: AppColors.warning,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PatientMiniCard extends StatelessWidget {
  final DemandeAffectation demande;
  const _PatientMiniCard({required this.demande});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDFA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _teal.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(
              color: _tealLight,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                demande.patientNom.isNotEmpty
                    ? demande.patientNom[0].toUpperCase()
                    : '?',
                style: const TextStyle(
                  color: _tealDark,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  demande.patientNom,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                Text(
                  demande.patientEmail,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TabBadge extends StatelessWidget {
  final int nb;
  final Color color;
  const _TabBadge({required this.nb, this.color = AppColors.danger});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        '$nb',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final bool estEnAttente;
  const _EmptyState({required this.estEnAttente});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            estEnAttente ? Icons.inbox_outlined : Icons.history_rounded,
            size: 72,
            color: _teal.withValues(alpha: 0.25),
          ),
          const SizedBox(height: 16),
          Text(
            estEnAttente ? 'Aucune demande en attente' : 'Aucun historique',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            estEnAttente
                ? 'Vous n\'avez pas de nouvelle demande d\'affectation patient.'
                : 'Les demandes acceptées et refusées apparaîtront ici.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  const _InfoRow({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 6),
        Text(text, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
