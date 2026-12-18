import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../users/medecin/data/models/medecin_model.dart';
import '../../data/repositories/affectation_repository.dart';
import '../bloc/affectation_bloc.dart';
import '../bloc/affectation_event.dart';
import '../bloc/affectation_state.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE — fournit son propre BlocProvider
// ─────────────────────────────────────────────────────────────────────────────

class PatientRechercheMedecinPage extends StatelessWidget {
  const PatientRechercheMedecinPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AffectationBloc()..add(const LoadMedecins()),
      child: const _RechercheMedecinView(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE PRINCIPALE
// ─────────────────────────────────────────────────────────────────────────────

class _RechercheMedecinView extends StatefulWidget {
  const _RechercheMedecinView();

  @override
  State<_RechercheMedecinView> createState() => _RechercheMedecinViewState();
}

class _RechercheMedecinViewState extends State<_RechercheMedecinView> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearch() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<AffectationBloc>().add(
          RechercherMedecins(_searchCtrl.text),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Trouver un médecin'),
        backgroundColor: AppColors.primaryDark,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              _searchCtrl.clear();
              context.read<AffectationBloc>().add(const LoadMedecins());
            },
          ),
        ],
      ),
      body: BlocConsumer<AffectationBloc, AffectationState>(
        listener: (ctx, state) {
          if (state is AffectationError) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          } else if (state is DemandeEnvoyee) {
            _showDemandeConfirmation(ctx, state.medecinNom);
          } else if (state is DemandeAnnulee) {
            ScaffoldMessenger.of(ctx).showSnackBar(
              const SnackBar(
                content: Text('Demande annulée.'),
                backgroundColor: AppColors.warning,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (ctx, state) {
          final isLoading = state is AffectationLoading;

          List<MedecinModel> medecins = [];
          RelationMedecin? relation;

          if (state is MedecinsLoaded) {
            medecins = state.medecins;
            relation = state.relationCourante;
          }

          return Column(
            children: [
              // ── Bannière médecin actuel ─────────────────────────────────
              if (relation != null) _RelationBanner(relation: relation),

              // ── Barre de recherche ──────────────────────────────────────
              _buildSearchBar(),

              // ── Compteur résultats ──────────────────────────────────────
              if (!isLoading && medecins.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      Text(
                        '${medecins.length} médecin(s) disponible(s)',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),

              // ── Liste ───────────────────────────────────────────────────
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : medecins.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        color: AppColors.primary,
                        onRefresh: () async => ctx.read<AffectationBloc>().add(
                          const LoadMedecins(),
                        ),
                        child: ListView.separated(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          itemCount: medecins.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (ctx, i) => _MedecinCard(
                            medecin: medecins[i],
                            relationCourante: relation,
                            onTap: () =>
                                _openDetail(ctx, medecins[i], relation),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  // ── Barre de recherche ──────────────────────────────────────────────────────

  Widget _buildSearchBar() {
    return Container(
      color: AppColors.primaryDark,
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
      child: TextField(
        controller: _searchCtrl,
        decoration: InputDecoration(
          hintText: 'Rechercher par nom, prénom, spécialité…',
          hintStyle: const TextStyle(
            fontSize: 14,
            color: AppColors.textTertiary,
          ),
          prefixIcon: const Icon(Icons.search, color: AppColors.textSecondary),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchCtrl.clear();
                    context.read<AffectationBloc>().add(const LoadMedecins());
                  },
                )
              : null,
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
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
            Icons.medical_services_outlined,
            size: 72,
            color: AppColors.borderLight,
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucun médecin trouvé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Essayez un autre terme de recherche.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () {
              _searchCtrl.clear();
              context.read<AffectationBloc>().add(const LoadMedecins());
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Voir tous les médecins'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation vers détail ──────────────────────────────────────────────────

  void _openDetail(
    BuildContext ctx,
    MedecinModel medecin,
    RelationMedecin? relation,
  ) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<AffectationBloc>(),
        child: _MedecinDetailSheet(
          medecin: medecin,
          relationCourante: relation,
        ),
      ),
    );
  }

  // ── Confirmation demande envoyée ────────────────────────────────────────────

  void _showDemandeConfirmation(BuildContext ctx, String nomMedecin) {
    showDialog(
      context: ctx,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 40,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Demande envoyée !',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text(
              '$nomMedecin a reçu votre demande de suivi.\n\n'
              'Une notification lui a été envoyée. '
              'Vous serez informé(e) dès qu\'il l\'accepte ou la refuse.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            // Schéma du flux
            _FluxNotificationSchema(),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              minimumSize: const Size(160, 44),
            ),
            child: const Text('Compris'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  BANNIÈRE MÉDECIN ACTUEL
// ─────────────────────────────────────────────────────────────────────────────

class _RelationBanner extends StatelessWidget {
  final RelationMedecin relation;

  const _RelationBanner({required this.relation});

  @override
  Widget build(BuildContext context) {
    final isActif = relation.estActif;
    final color = isActif ? AppColors.primary : AppColors.warning;
    final bgColor = isActif
        ? AppColors.primaryContainer
        : AppColors.warningLight;
    final icon = isActif ? Icons.check_circle_rounded : Icons.pending_rounded;
    final label = isActif ? 'Médecin actuel' : 'Demande en attente';

    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Dr. ${relation.nomComplet}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (relation.medecinSpecialite != null)
                  Text(
                    relation.medecinSpecialite!,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (relation.enAttente)
            TextButton(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => BlocProvider.value(
                  value: context.read<AffectationBloc>(),
                  child: _ConfirmAnnulerDialog(
                    medecinId: relation.medecinId,
                    medecinNom: relation.nomComplet,
                  ),
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
              child: const Text('Annuler', style: TextStyle(fontSize: 12)),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CARD MÉDECIN DANS LA LISTE
// ─────────────────────────────────────────────────────────────────────────────

class _MedecinCard extends StatelessWidget {
  final MedecinModel medecin;
  final RelationMedecin? relationCourante;
  final VoidCallback onTap;

  const _MedecinCard({
    required this.medecin,
    required this.relationCourante,
    required this.onTap,
  });

  String? get _statut {
    if (relationCourante == null) return null;
    if (relationCourante!.medecinId == medecin.id) {
      return relationCourante!.statut;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final statut = _statut;
    final isActif = statut == DemandeStatut.acceptee;
    final enAttente = statut == DemandeStatut.enAttente;

    Color? borderColor;
    if (isActif) borderColor = AppColors.primary;
    if (enAttente) borderColor = AppColors.warning;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor ?? AppColors.borderLight,
            width: borderColor != null ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 52,
              height: 52,
              decoration: const BoxDecoration(
                color: AppColors.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${medecin.prenom.isNotEmpty ? medecin.prenom[0] : ''}${medecin.nom.isNotEmpty ? medecin.nom[0] : ''}'
                      .toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Infos
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Dr. ${medecin.nomComplet}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    medecin.specialite ?? 'Médecin généraliste',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (medecin.telephone != null &&
                      medecin.telephone!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      medecin.telephone!,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Badge statut + flèche
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (isActif)
                  const _StatutBadge(label: 'Actuel', color: AppColors.primary)
                else if (enAttente)
                  const _StatutBadge(
                    label: 'En attente',
                    color: AppColors.warning,
                  )
                else
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textTertiary,
                  ),
                if (isActif || enAttente)
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Icon(
                      Icons.chevron_right,
                      color: AppColors.textTertiary,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  BOTTOM SHEET DÉTAIL MÉDECIN
// ─────────────────────────────────────────────────────────────────────────────

class _MedecinDetailSheet extends StatelessWidget {
  final MedecinModel medecin;
  final RelationMedecin? relationCourante;

  const _MedecinDetailSheet({
    required this.medecin,
    required this.relationCourante,
  });

  String? get _statut {
    if (relationCourante?.medecinId == medecin.id) {
      return relationCourante!.statut;
    }
    return null;
  }

  bool get _dejaAffecteAutre =>
      relationCourante != null && relationCourante!.medecinId != medecin.id;

  @override
  Widget build(BuildContext context) {
    final statut = _statut;
    final isActif = statut == DemandeStatut.acceptee;
    final enAttente = statut == DemandeStatut.enAttente;
    final peutEnvoyer = statut == null && !_dejaAffecteAutre;

    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      minChildSize: 0.4,
      expand: false,
      builder: (ctx, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.all(24),
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderLight,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // En-tête
            Row(
              children: [
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${medecin.prenom.isNotEmpty ? medecin.prenom[0] : ''}${medecin.nom.isNotEmpty ? medecin.nom[0] : ''}'
                          .toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 24,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Dr. ${medecin.nomComplet}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        medecin.specialite ?? 'Médecin généraliste',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Statut actuel
            if (isActif) ...[
              const _StatusCard(
                icon: Icons.check_circle_rounded,
                color: AppColors.primary,
                title: 'Votre médecin actuel',
                subtitle: 'Ce médecin assure actuellement votre suivi médical.',
              ),
              const SizedBox(height: 16),
            ] else if (enAttente) ...[
              const _StatusCard(
                icon: Icons.pending_rounded,
                color: AppColors.warning,
                title: 'Demande en attente',
                subtitle:
                    'Votre demande a été envoyée. Le médecin doit la valider.',
              ),
              const SizedBox(height: 16),
            ] else if (_dejaAffecteAutre) ...[
              const _StatusCard(
                icon: Icons.info_outline_rounded,
                color: AppColors.textSecondary,
                title: 'Vous avez déjà un suivi médical',
                subtitle:
                    'Annulez votre demande actuelle pour choisir un autre médecin.',
              ),
              const SizedBox(height: 16),
            ],

            // Infos de contact
            _InfoSection(
              title: 'Contact',
              items: [
                if (medecin.email.isNotEmpty)
                  _InfoItem(icon: Icons.email_outlined, text: medecin.email),
                if (medecin.telephone != null && medecin.telephone!.isNotEmpty)
                  _InfoItem(
                    icon: Icons.phone_outlined,
                    text: medecin.telephone!,
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Explication du flux de notification
            if (peutEnvoyer) ...[
              _NotificationFluxCard(),
              const SizedBox(height: 20),
            ],

            // Boutons d'action
            if (peutEnvoyer)
              _ActionButton(
                label: 'Envoyer une demande de suivi',
                icon: Icons.send_rounded,
                color: AppColors.primary,
                onTap: () {
                  Navigator.pop(ctx);
                  _confirmEnvoyer(
                    context,
                    medecin.id,
                    'Dr. ${medecin.nomComplet}',
                  );
                },
              )
            else if (enAttente)
              _ActionButton(
                label: 'Annuler ma demande',
                icon: Icons.cancel_outlined,
                color: AppColors.danger,
                outlined: true,
                onTap: () {
                  Navigator.pop(ctx);
                  showDialog(
                    context: context,
                    builder: (_) => BlocProvider.value(
                      value: context.read<AffectationBloc>(),
                      child: _ConfirmAnnulerDialog(
                        medecinId: medecin.id,
                        medecinNom: medecin.nomComplet,
                      ),
                    ),
                  );
                },
              ),

            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  void _confirmEnvoyer(BuildContext ctx, String medecinId, String nomMedecin) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Confirmer la demande'),
        content: Text(
          'Envoyer une demande de suivi à $nomMedecin ?\n\n'
          'Il sera notifié et devra valider votre demande.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Annuler'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(dialogCtx);
              ctx.read<AffectationBloc>().add(
                EnvoyerDemandeAffectation(medecinId),
              );
            },
            icon: const Icon(Icons.send_rounded, size: 16),
            label: const Text('Envoyer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  DIALOG CONFIRMATION ANNULATION
// ─────────────────────────────────────────────────────────────────────────────

class _ConfirmAnnulerDialog extends StatelessWidget {
  final String medecinId;
  final String medecinNom;

  const _ConfirmAnnulerDialog({
    required this.medecinId,
    required this.medecinNom,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Text('Annuler la demande'),
      content: Text(
        'Annuler votre demande de suivi auprès de Dr. $medecinNom ?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Non'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            context.read<AffectationBloc>().add(
              AnnulerDemandeAffectation(medecinId),
            );
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.danger,
            foregroundColor: Colors.white,
          ),
          child: const Text('Oui, annuler'),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  WIDGETS ATOMIQUES
// ─────────────────────────────────────────────────────────────────────────────

class _StatutBadge extends StatelessWidget {
  final String label;
  final Color color;
  const _StatutBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;

  const _StatusCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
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

class _InfoSection extends StatelessWidget {
  final String title;
  final List<_InfoItem> items;

  const _InfoSection({required this.title, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        ...items,
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.textSecondary),
          const SizedBox(width: 8),
          Text(
            text,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _NotificationFluxCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: AppColors.primary,
                size: 16,
              ),
              SizedBox(width: 6),
              Text(
                'Comment ça fonctionne ?',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          _FluxStep(nb: '1', text: 'Vous envoyez votre demande'),
          _FluxStep(
            nb: '2',
            text: 'Le médecin reçoit une notification push et in-app',
          ),
          _FluxStep(
            nb: '3',
            text: 'Il valide ou refuse depuis son tableau de bord',
          ),
          _FluxStep(nb: '4', text: 'Vous êtes notifié(e) de sa réponse'),
        ],
      ),
    );
  }
}

class _FluxStep extends StatelessWidget {
  final String nb;
  final String text;
  const _FluxStep({required this.nb, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                nb,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FluxNotificationSchema extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const _FluxIcon(
          icon: Icons.person_rounded,
          label: 'Vous',
          color: AppColors.primary,
        ),
        _Arrow(),
        const _FluxIcon(
          icon: Icons.notifications_rounded,
          label: 'Notif',
          color: AppColors.warning,
        ),
        _Arrow(),
        const _FluxIcon(
          icon: Icons.medical_services_rounded,
          label: 'Médecin',
          color: Color(0xFF0D9488),
        ),
        _Arrow(),
        const _FluxIcon(
          icon: Icons.check_rounded,
          label: 'Réponse',
          color: AppColors.success,
        ),
      ],
    );
  }
}

class _FluxIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _FluxIcon({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            color: color,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _Arrow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Icon(
        Icons.arrow_forward_rounded,
        size: 16,
        color: AppColors.textTertiary,
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool outlined;
  final VoidCallback onTap;

  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    this.outlined = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (outlined) {
      return SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18),
          label: Text(label),
          style: OutlinedButton.styleFrom(
            foregroundColor: color,
            side: BorderSide(color: color),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
