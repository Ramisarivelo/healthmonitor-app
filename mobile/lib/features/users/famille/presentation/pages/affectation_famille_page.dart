// ============================================================
// affectation_famille_page.dart — Affectation patient ↔ famille
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/constants/app_colors.dart';
import '../../../../users/medecin/presentation/bloc/utilisateur_bloc.dart';
import '../../../../users/medecin/presentation/bloc/utilisateur_event.dart';
import '../../../../users/medecin/presentation/bloc/utilisateur_state.dart';
import '../../../../users/medecin/data/models/utilisateur_model.dart';
import '../../../../users/medecin/data/repositories/utilisateur_repository.dart';
import '../../../../users/medecin/presentation/widgets/user_widgets.dart';

class AffectationFamillePage extends StatefulWidget {
  final UtilisateurModel patient;

  const AffectationFamillePage({super.key, required this.patient});

  @override
  State<AffectationFamillePage> createState() => _AffectationFamillePageState();
}

class _AffectationFamillePageState extends State<AffectationFamillePage> {
  List<UtilisateurModel> _familles = [];
  bool _loadingListes = false;

  final TextEditingController _nomCtrl = TextEditingController();
  final TextEditingController _prenomCtrl = TextEditingController();
  String? _selectedLien;

  String? _selectedFamilleId;

  @override
  void initState() {
    super.initState();
    _chargerListes();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerListes() async {
    setState(() => _loadingListes = true);
    try {
      final repo = UtilisateurRepository();
      final f = await repo.listerFamille();
      if (mounted) {
        setState(() {
          _familles = f;
        });
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, 'Erreur de chargement: $e');
    }
    if (mounted) setState(() => _loadingListes = false);
  }

  void _affecterFamille() {
    if (_selectedFamilleId == null) {
      showErrorSnack(context, 'Sélectionnez un proche.');
      return;
    }
    if (_selectedLien == null) {
      showErrorSnack(context, 'Sélectionnez le lien de parenté.');
      return;
    }
    context.read<UtilisateurBloc>().add(
      AffecterFamille(
        patientId: widget.patient.id,
        familleId: _selectedFamilleId!,
        lienParente: _selectedLien!,
      ),
    );
  }

  void _retirerFamille(String familleId) {
    showDialog(
      context: context,
      builder: (_) => DialogSuppression(
        titre: 'Retirer le proche',
        message: 'Voulez-vous retirer ce proche du patient ?',
        onConfirmer: () => context.read<UtilisateurBloc>().add(
          RetirerFamille(patientId: widget.patient.id, familleId: familleId),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<UtilisateurBloc, UtilisateurState>(
      listener: (ctx, state) {
        if (state is AffectationReussie) {
          showSuccessSnack(ctx, state.message);
          setState(() {
            _nomCtrl.clear();
            _prenomCtrl.clear();
            _selectedLien = null;
          });
          ctx.read<UtilisateurBloc>().add(
            ChargerDetailUtilisateur(widget.patient.id),
          );
        }
        if (state is RetraitAffectationReussi) {
          showSuccessSnack(ctx, state.message);
          ctx.read<UtilisateurBloc>().add(
            ChargerDetailUtilisateur(widget.patient.id),
          );
        }
        if (state is UtilisateurErreur) {
          showErrorSnack(ctx, state.message);
          ctx.read<UtilisateurBloc>().add(const ResetStatutUtilisateur());
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: AppColors.textPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Affectation Famille',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                widget.patient.nomComplet,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(height: 1, color: AppColors.borderLight),
          ),
        ),
        body: _loadingListes
            ? const Center(child: CircularProgressIndicator())
            : _TabFamille(
                familles: _familles,
                patient: widget.patient,
                nomCtrl: _nomCtrl,
                prenomCtrl: _prenomCtrl,
                selectedLien: _selectedLien,
                selectedFamilleId: _selectedFamilleId,
                onSelectedFamille: (id) =>
                    setState(() => _selectedFamilleId = id),
                onLien: (l) => setState(() => _selectedLien = l),
                onAffecter: _affecterFamille,
                onRetirer: _retirerFamille,
              ),
      ),
    );
  }
}

class _TabFamille extends StatelessWidget {
  final List<UtilisateurModel> familles;
  final UtilisateurModel patient;
  final TextEditingController nomCtrl;
  final TextEditingController prenomCtrl;
  final String? selectedLien;
  final void Function(String?) onLien;
  final VoidCallback onAffecter;
  final void Function(String) onRetirer;

  final String? selectedFamilleId;
  final void Function(String?)? onSelectedFamille;

  const _TabFamille({
    required this.familles,
    required this.patient,
    required this.nomCtrl,
    required this.prenomCtrl,
    required this.selectedLien,
    required this.onLien,
    required this.onAffecter,
    required this.onRetirer,
    this.selectedFamilleId,
    this.onSelectedFamille,
  });

  @override
  Widget build(BuildContext context) {
    final disponibles = familles
        .where((f) => !patient.famille.any((pf) => pf.id == f.id))
        .toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionCard(
            titre: 'Affecter un proche',
            icon: Icons.add_circle_outline,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedFamilleId,
                  hint: const Text(
                    'Sélectionner un proche',
                    style: TextStyle(fontSize: 14),
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.person_outline,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.borderLight,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.borderLight,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  items: disponibles
                      .map(
                        (f) => DropdownMenuItem(
                          value: f.id,
                          child: Text(
                            f.nomComplet,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onSelectedFamille,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedLien,
                  hint: const Text(
                    'Lien de parenté',
                    style: TextStyle(fontSize: 14),
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.link,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.borderLight,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.borderLight,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                        width: 2,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  items: liensParente
                      .map(
                        (l) => DropdownMenuItem(
                          value: l['value'],
                          child: Text(
                            l['label']!,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onLien,
                ),
                const SizedBox(height: 14),
                BoutonPrincipal(
                  label: 'Affecter ce proche',
                  icon: Icons.link,
                  isLoading:
                      context.watch<UtilisateurBloc>().state
                          is UtilisateurActionEnCours,
                  onPressed: onAffecter,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _SectionCard(
            titre: 'Proches affectés (${patient.famille.length})',
            icon: Icons.people_outline,
            child: patient.famille.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'Aucun proche affecté',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  )
                : Column(
                    children: patient.famille
                        .map(
                          (f) => _AffectationTile(
                            nom: f.nomComplet,
                            email: f.email,
                            icon: Icons.family_restroom_outlined,
                            color: AppColors.primary,
                            subtitle: f.lienParenteLabel,
                            onRetirer: () => onRetirer(f.id),
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String titre;
  final IconData icon;
  final Widget child;

  const _SectionCard({
    required this.titre,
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
                  titre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.borderLight),
          Padding(padding: const EdgeInsets.all(14), child: child),
        ],
      ),
    );
  }
}

class _AffectationTile extends StatelessWidget {
  final String nom;
  final String email;
  final IconData icon;
  final Color color;
  final String? subtitle;
  final VoidCallback onRetirer;

  const _AffectationTile({
    required this.nom,
    required this.email,
    required this.icon,
    required this.color,
    required this.onRetirer,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(icon, size: 16, color: color),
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
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  subtitle ?? email,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.remove_circle_outline,
              color: Colors.red,
              size: 20,
            ),
            onPressed: onRetirer,
            tooltip: 'Retirer',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
