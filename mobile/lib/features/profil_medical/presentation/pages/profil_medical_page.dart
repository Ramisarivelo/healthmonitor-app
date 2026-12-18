import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';
import '../../data/repositories/profil_medical_repository.dart';
import '../bloc/profil_medical_bloc.dart';
import '../bloc/profil_medical_event.dart';
import '../bloc/profil_medical_state.dart';
import '../widgets/profil_info_form.dart';
import '../widgets/allergie_sheet.dart';
import '../widgets/maladie_sheet.dart';
import '../widgets/medicament_sheet.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE — fournit son propre BlocProvider
// ─────────────────────────────────────────────────────────────────────────────

class ProfilMedicalPage extends StatelessWidget {
  final String utilisateurId;

  const ProfilMedicalPage({super.key, required this.utilisateurId});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          ProfilMedicalBloc(repository: ProfilMedicalRepository())
            ..add(LoadProfilMedical(utilisateurId)),
      child: _ProfilMedicalView(utilisateurId: utilisateurId),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE PRINCIPALE — 4 onglets
// ─────────────────────────────────────────────────────────────────────────────

class _ProfilMedicalView extends StatefulWidget {
  final String utilisateurId;

  const _ProfilMedicalView({required this.utilisateurId});

  @override
  State<_ProfilMedicalView> createState() => _ProfilMedicalViewState();
}

class _ProfilMedicalViewState extends State<_ProfilMedicalView>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfilMedicalBloc, ProfilMedicalState>(
      listener: (ctx, state) {
        if (state is ProfilMedicalSaved ||
            state is ProfilMedicalRelationSuccess) {
          final msg = state is ProfilMedicalRelationSuccess
              ? state.message
              : 'Profil médical enregistré.';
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
                  Text(msg),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );
        } else if (state is ProfilMedicalError) {
          // ── Gestion améliorée : détection du message "profil existe déjà" ──
          String message = state.message;
          if (message.contains('existe déjà')) {
            // Proposer la mise à jour au lieu d'afficher simplement une erreur
            showDialog(
              context: ctx,
              builder: (_) => AlertDialog(
                title: const Text('Profil déjà existant'),
                content: const Text(
                  'Un profil médical existe déjà pour cet utilisateur. '
                  'Souhaitez-vous le consulter ou le modifier ?',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('Annuler'),
                  ),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      // Recharger le profil existant
                      ctx.read<ProfilMedicalBloc>().add(
                        LoadProfilMedical(widget.utilisateurId),
                      );
                    },
                    child: const Text('Consulter / Modifier'),
                  ),
                ],
              ),
            );
          } else {
            ScaffoldMessenger.of(ctx).showSnackBar(
              SnackBar(
                content: Text(message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        } else if (state is ProfilMedicalDeleted) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            const SnackBar(
              content: Text('Profil médical supprimé.'),
              backgroundColor: AppColors.warning,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (ctx, state) {
        final bool isLoading = state is ProfilMedicalLoading;
        final bool isSubLoading = state is ProfilMedicalSubLoading;
        ProfilMedicalModel? profil;

        if (state is ProfilMedicalLoaded) profil = state.profilMedical;
        if (state is ProfilMedicalSaved) profil = state.profilMedical;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(profil),
          body: Column(
            children: [
              // ── Barre de complétion ─────────────────────────────────────
              if (profil != null) _CompletionBar(score: profil.completionScore),

              // ── Alerte profil vide ──────────────────────────────────────
              if (state is ProfilMedicalEmpty || state is ProfilMedicalDeleted)
                _EmptyBanner(onCreer: () => _openInfoForm(ctx, null)),

              // ── Tab Bar ─────────────────────────────────────────────────
              if (profil != null) _buildTabBar(profil),

              // ── Contenu ─────────────────────────────────────────────────
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      )
                    : isSubLoading
                    ? Stack(
                        children: [
                          _buildTabContent(ctx, profil),
                          const _SubLoadingOverlay(),
                        ],
                      )
                    : _buildTabContent(ctx, profil),
              ),
            ],
          ),
          floatingActionButton: profil != null ? _buildFab(ctx, profil) : null,
        );
      },
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────

  AppBar _buildAppBar(ProfilMedicalModel? profil) {
    return AppBar(
      title: const Text('Mon profil médical'),
      backgroundColor: AppColors.primaryDark,
      foregroundColor: Colors.white,
      elevation: 0,
      actions: [
        if (profil != null)
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            tooltip: 'Modifier les infos générales',
            onPressed: () => _openInfoForm(context, profil),
          ),
        if (profil != null)
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualiser',
            onPressed: () => context.read<ProfilMedicalBloc>().add(
              LoadProfilMedical(widget.utilisateurId),
            ),
          ),
      ],
    );
  }

  // ── Tab Bar ─────────────────────────────────────────────────────────────────

  Widget _buildTabBar(ProfilMedicalModel profil) {
    return Container(
      color: AppColors.primaryDark,
      child: TabBar(
        controller: _tabCtrl,
        isScrollable: true,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        tabs: [
          const Tab(
            icon: Icon(Icons.person_rounded, size: 16),
            text: 'Général',
          ),
          Tab(
            child: _TabWithBadge(
              icon: Icons.warning_amber_rounded,
              label: 'Allergies',
              count: profil.allergies.length,
              badgeColor: AppColors.danger,
            ),
          ),
          Tab(
            child: _TabWithBadge(
              icon: Icons.healing_rounded,
              label: 'Maladies',
              count: profil.maladiesChroniques.length,
              badgeColor: AppColors.warning,
            ),
          ),
          Tab(
            child: _TabWithBadge(
              icon: Icons.medication_rounded,
              label: 'Médicaments',
              count: profil.medicaments.length,
              badgeColor: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Contenu des onglets ─────────────────────────────────────────────────────

  Widget _buildTabContent(BuildContext ctx, ProfilMedicalModel? profil) {
    if (profil == null) {
      return const SizedBox.shrink();
    }
    return TabBarView(
      controller: _tabCtrl,
      children: [
        _TabGeneral(profil: profil, onEdit: () => _openInfoForm(ctx, profil)),
        _TabAllergies(
          profil: profil,
          onAdd: () => _openAllergieSheet(ctx, profil.id!, null),
          onEdit: (a) => _openAllergieSheet(ctx, profil.id!, a),
          onDelete: (a) => _confirmDelete(
            ctx,
            'Supprimer l\'allergie "${a.substance}" ?',
            () => ctx.read<ProfilMedicalBloc>().add(
              DeleteAllergie(profilId: profil.id!, allergieId: a.id!),
            ),
          ),
        ),
        _TabMaladies(
          profil: profil,
          onAdd: () => _openMaladieSheet(ctx, profil.id!, null),
          onEdit: (m) => _openMaladieSheet(ctx, profil.id!, m),
          onDelete: (m) => _confirmDelete(
            ctx,
            'Supprimer la maladie "${m.nom}" ?',
            () => ctx.read<ProfilMedicalBloc>().add(
              DeleteMaladie(profilId: profil.id!, maladieId: m.id!),
            ),
          ),
        ),
        _TabMedicaments(
          profil: profil,
          onAdd: () => _openMedicamentSheet(ctx, profil.id!, null),
          onEdit: (m) => _openMedicamentSheet(ctx, profil.id!, m),
          onDelete: (m) => _confirmDelete(
            ctx,
            'Supprimer le médicament "${m.nom}" ?',
            () => ctx.read<ProfilMedicalBloc>().add(
              DeleteMedicament(profilId: profil.id!, medicamentId: m.id!),
            ),
          ),
        ),
      ],
    );
  }

  // ── FAB contextuel selon l'onglet actif ─────────────────────────────────────

  Widget _buildFab(BuildContext ctx, ProfilMedicalModel profil) {
    return AnimatedBuilder(
      animation: _tabCtrl,
      builder: (_, __) {
        final tab = _tabCtrl.index;
        if (tab == 0) return const SizedBox.shrink();

        final configs = [
          null,
          (
            'Ajouter une allergie',
            () => _openAllergieSheet(ctx, profil.id!, null),
          ),
          (
            'Ajouter une maladie',
            () => _openMaladieSheet(ctx, profil.id!, null),
          ),
          (
            'Ajouter un médicament',
            () => _openMedicamentSheet(ctx, profil.id!, null),
          ),
        ];

        final cfg = configs[tab];
        if (cfg == null) return const SizedBox.shrink();

        return FloatingActionButton.extended(
          onPressed: cfg.$2,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            cfg.$1,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        );
      },
    );
  }

  // ── Navigations vers bottom sheets ──────────────────────────────────────────

  void _openInfoForm(BuildContext ctx, ProfilMedicalModel? profil) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<ProfilMedicalBloc>(),
        child: ProfilInfoForm(
          utilisateurId: widget.utilisateurId,
          profilExistant: profil,
        ),
      ),
    );
  }

  void _openAllergieSheet(
    BuildContext ctx,
    String profilId,
    AllergieModel? allergie,
  ) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<ProfilMedicalBloc>(),
        child: AllergieSheet(profilId: profilId, allergie: allergie),
      ),
    );
  }

  void _openMaladieSheet(
    BuildContext ctx,
    String profilId,
    MaladieChronique? maladie,
  ) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<ProfilMedicalBloc>(),
        child: MaladieSheet(profilId: profilId, maladie: maladie),
      ),
    );
  }

  void _openMedicamentSheet(
    BuildContext ctx,
    String profilId,
    MedicamentModel? medicament,
  ) {
    showModalBottomSheet(
      context: ctx,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: ctx.read<ProfilMedicalBloc>(),
        child: MedicamentSheet(profilId: profilId, medicament: medicament),
      ),
    );
  }

  void _confirmDelete(
    BuildContext ctx,
    String message,
    VoidCallback onConfirm,
  ) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Confirmer la suppression'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              onConfirm();
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ONGLET GÉNÉRAL
// ═══════════════════════════════════════════════════════════════════════════

class _TabGeneral extends StatelessWidget {
  final ProfilMedicalModel profil;
  final VoidCallback onEdit;

  const _TabGeneral({required this.profil, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Identité ────────────────────────────────────────────────────
          _InfoCard(
            title: 'Identité & mensurations',
            icon: Icons.person_rounded,
            color: AppColors.primary,
            children: [
              _InfoRow(
                label: 'Groupe sanguin',
                value: profil.groupeSanguin ?? '—',
                icon: Icons.bloodtype_rounded,
                color: AppColors.danger,
              ),
              _InfoRow(
                label: 'Sexe',
                value: ProfilMedicalModel.sexesLabels[profil.sexe] ?? '—',
                icon: Icons.person_outline,
                color: AppColors.primary,
              ),
              if (profil.dateNaissance != null)
                _InfoRow(
                  label: 'Date de naissance',
                  value: _formatDate(profil.dateNaissance!),
                  icon: Icons.cake_rounded,
                  color: Colors.purple,
                ),
              if (profil.age != null)
                _InfoRow(
                  label: 'Âge',
                  value: '${profil.age} ans',
                  icon: Icons.timelapse_rounded,
                  color: Colors.indigo,
                ),
              if (profil.poidsKg != null)
                _InfoRow(
                  label: 'Poids',
                  value: '${profil.poidsKg!.toStringAsFixed(1)} kg',
                  icon: Icons.monitor_weight_rounded,
                  color: AppColors.warning,
                ),
              if (profil.tailleCm != null)
                _InfoRow(
                  label: 'Taille',
                  value: '${profil.tailleCm!.toStringAsFixed(0)} cm',
                  icon: Icons.height_rounded,
                  color: AppColors.ai,
                ),
              if (profil.imc != null)
                _InfoRow(
                  label: 'IMC',
                  value:
                      '${profil.imc!.toStringAsFixed(1)} — ${profil.imcLabel}',
                  icon: Icons.calculate_rounded,
                  color: _imcColor(profil.imc!),
                ),
            ],
          ),
          const SizedBox(height: 16),

          // ── Notes médicales ─────────────────────────────────────────────
          if (profil.notesMedicales != null &&
              profil.notesMedicales!.isNotEmpty)
            _InfoCard(
              title: 'Notes médicales',
              icon: Icons.notes_rounded,
              color: AppColors.textSecondary,
              children: [
                Text(
                  profil.notesMedicales!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 16),

          // ── Résumé rapide ────────────────────────────────────────────────
          _InfoCard(
            title: 'Résumé du profil',
            icon: Icons.summarize_rounded,
            color: AppColors.ai,
            children: [
              _CountRow(
                label: 'Allergies',
                count: profil.allergies.length,
                color: AppColors.danger,
              ),
              const SizedBox(height: 6),
              _CountRow(
                label: 'Maladies chroniques',
                count: profil.maladiesChroniques.length,
                color: AppColors.warning,
              ),
              const SizedBox(height: 6),
              _CountRow(
                label: 'Médicaments actifs',
                count: profil.medicaments.where((m) => m.actif).length,
                color: AppColors.primary,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // ── Bouton supprimer ─────────────────────────────────────────────
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: () => _confirmDelete(context, profil),
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Supprimer le profil médical'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: BorderSide(
                  color: AppColors.danger.withValues(alpha: 0.5),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext ctx, ProfilMedicalModel profil) {
    showDialog(
      context: ctx,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Supprimer le profil'),
        content: const Text(
          'Voulez-vous vraiment supprimer ce profil médical ?\n\n'
          'Toutes les allergies, maladies et médicaments associés seront supprimés. '
          'Cette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(dialogCtx);
              ctx.read<ProfilMedicalBloc>().add(
                DeleteProfilMedical(profil.utilisateurId),
              );
            },
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Color _imcColor(double imc) {
    if (imc < 18.5) return Colors.blue;
    if (imc < 25) return AppColors.success;
    if (imc < 30) return AppColors.warning;
    return AppColors.danger;
  }

  String _formatDate(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
}

// ═══════════════════════════════════════════════════════════════════════════
//  ONGLET ALLERGIES
// ═══════════════════════════════════════════════════════════════════════════

class _TabAllergies extends StatelessWidget {
  final ProfilMedicalModel profil;
  final VoidCallback onAdd;
  final void Function(AllergieModel) onEdit;
  final void Function(AllergieModel) onDelete;

  const _TabAllergies({
    required this.profil,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final allergies = profil.allergies;

    if (allergies.isEmpty) {
      return _EmptyRelation(
        icon: Icons.warning_amber_rounded,
        label: 'Aucune allergie enregistrée',
        subtitle: 'Appuyez sur + pour ajouter une allergie',
        color: AppColors.danger,
        onAdd: onAdd,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: allergies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final a = allergies[i];
        return _AllergieCard(
          allergie: a,
          onEdit: () => onEdit(a),
          onDelete: () => onDelete(a),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ONGLET MALADIES
// ═══════════════════════════════════════════════════════════════════════════

class _TabMaladies extends StatelessWidget {
  final ProfilMedicalModel profil;
  final VoidCallback onAdd;
  final void Function(MaladieChronique) onEdit;
  final void Function(MaladieChronique) onDelete;

  const _TabMaladies({
    required this.profil,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final maladies = profil.maladiesChroniques;

    if (maladies.isEmpty) {
      return _EmptyRelation(
        icon: Icons.healing_rounded,
        label: 'Aucune maladie chronique enregistrée',
        subtitle: 'Appuyez sur + pour ajouter',
        color: AppColors.warning,
        onAdd: onAdd,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: maladies.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final m = maladies[i];
        return _MaladieCard(
          maladie: m,
          onEdit: () => onEdit(m),
          onDelete: () => onDelete(m),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ONGLET MÉDICAMENTS
// ═══════════════════════════════════════════════════════════════════════════

class _TabMedicaments extends StatelessWidget {
  final ProfilMedicalModel profil;
  final VoidCallback onAdd;
  final void Function(MedicamentModel) onEdit;
  final void Function(MedicamentModel) onDelete;

  const _TabMedicaments({
    required this.profil,
    required this.onAdd,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final medicaments = profil.medicaments;

    if (medicaments.isEmpty) {
      return _EmptyRelation(
        icon: Icons.medication_rounded,
        label: 'Aucun médicament enregistré',
        subtitle: 'Appuyez sur + pour ajouter',
        color: AppColors.primary,
        onAdd: onAdd,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
      itemCount: medicaments.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final m = medicaments[i];
        return _MedicamentCard(
          medicament: m,
          onEdit: () => onEdit(m),
          onDelete: () => onDelete(m),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  CARDS SPÉCIFIQUES
// ═══════════════════════════════════════════════════════════════════════════

class _AllergieCard extends StatelessWidget {
  final AllergieModel allergie;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _AllergieCard({
    required this.allergie,
    required this.onEdit,
    required this.onDelete,
  });

  Color get _graviteColor {
    switch (allergie.gravite) {
      case 'anaphylactique':
        return AppColors.danger;
      case 'severe':
        return Colors.orange;
      case 'moderee':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return _RelationCard(
      leadingIcon: Icons.warning_amber_rounded,
      leadingColor: _graviteColor,
      title: allergie.substance,
      subtitle: '${allergie.typeLabel} · ${allergie.graviteLabel}',
      chips: [
        if (allergie.porteeBraceletAlerte)
          const _Chip(label: '🔴 Bracelet', color: AppColors.danger),
        if (allergie.confirmeeTest)
          const _Chip(label: '✓ Testé', color: AppColors.success),
      ],
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class _MaladieCard extends StatelessWidget {
  final MaladieChronique maladie;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MaladieCard({
    required this.maladie,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return _RelationCard(
      leadingIcon: Icons.healing_rounded,
      leadingColor: maladie.actif ? AppColors.warning : AppColors.textTertiary,
      title: maladie.nom,
      subtitle: [
        if (maladie.codeCim10 != null) maladie.codeCim10!,
        if (maladie.severite != null) maladie.severiteLabel,
        if (maladie.dateDiagnostic != null)
          'Depuis ${maladie.dateDiagnostic!.year}',
      ].join(' · '),
      chips: [
        if (!maladie.actif)
          const _Chip(label: 'Inactif', color: AppColors.textTertiary),
        if (maladie.sousControle)
          const _Chip(label: '✓ Sous contrôle', color: AppColors.success),
      ],
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

class _MedicamentCard extends StatelessWidget {
  final MedicamentModel medicament;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MedicamentCard({
    required this.medicament,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return _RelationCard(
      leadingIcon: Icons.medication_rounded,
      leadingColor: medicament.actif
          ? AppColors.primary
          : AppColors.textTertiary,
      title: medicament.nom,
      subtitle: [
        if (medicament.dosage != null) medicament.dosage!,
        if (medicament.frequence != null) medicament.frequence!,
        if (medicament.voieAdministration != null)
          medicament.voieAdministration!,
      ].join(' · '),
      chips: [
        if (!medicament.actif)
          const _Chip(label: 'Arrêté', color: AppColors.textTertiary),
        if (medicament.estSansOrdonnance)
          const _Chip(label: 'Sans ordonnance', color: AppColors.ai),
      ],
      onEdit: onEdit,
      onDelete: onDelete,
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  WIDGETS ATOMIQUES PARTAGÉS
// ═══════════════════════════════════════════════════════════════════════════

class _CompletionBar extends StatelessWidget {
  final int score;

  const _CompletionBar({required this.score});

  Color get _color {
    if (score >= 80) return AppColors.success;
    if (score >= 50) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.primaryDark,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Complétion du profil',
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
              Text(
                '$score%',
                style: TextStyle(
                  color: _color == AppColors.success
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score / 100,
              backgroundColor: Colors.white24,
              valueColor: AlwaysStoppedAnimation<Color>(_color),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyBanner extends StatelessWidget {
  final VoidCallback onCreer;
  const _EmptyBanner({required this.onCreer});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warningLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Profil médical non créé',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.warning,
                  ),
                ),
                Text(
                  'Créez votre profil pour un suivi médical optimal.',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onCreer,
            style: TextButton.styleFrom(foregroundColor: AppColors.primary),
            child: const Text('Créer'),
          ),
        ],
      ),
    );
  }
}

class _SubLoadingOverlay extends StatelessWidget {
  const _SubLoadingOverlay();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white.withValues(alpha: 0.6),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 12),
            Text(
              'Mise à jour…',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyRelation extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onAdd;

  const _EmptyRelation({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 72, color: color.withValues(alpha: 0.3)),
          const SizedBox(height: 16),
          Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter'),
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RelationCard extends StatelessWidget {
  final IconData leadingIcon;
  final Color leadingColor;
  final String title;
  final String subtitle;
  final List<Widget> chips;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RelationCard({
    required this.leadingIcon,
    required this.leadingColor,
    required this.title,
    required this.subtitle,
    required this.chips,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: leadingColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(leadingIcon, color: leadingColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                if (chips.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, children: chips),
                ],
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18),
                color: AppColors.primary,
                onPressed: onEdit,
                tooltip: 'Modifier',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: AppColors.danger,
                onPressed: onDelete,
                tooltip: 'Supprimer',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: EdgeInsets.zero,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _TabWithBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final int count;
  final Color badgeColor;

  const _TabWithBadge({
    required this.icon,
    required this.label,
    required this.count,
    required this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14),
        const SizedBox(width: 5),
        Text(label),
        if (count > 0) ...[
          const SizedBox(width: 5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: badgeColor,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$count',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;
  final List<Widget> children;

  const _InfoCard({
    required this.title,
    required this.icon,
    required this.color,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 14, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _CountRow extends StatelessWidget {
  final String label;
  final int count;
  final Color color;

  const _CountRow({
    required this.label,
    required this.count,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}
