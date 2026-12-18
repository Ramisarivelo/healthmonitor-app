// ============================================================
// affectation_page.dart — Affectation patient ↔ médecin/famille
// ============================================================

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/utilisateur_bloc.dart';
import '../bloc/utilisateur_event.dart';
import '../bloc/utilisateur_state.dart';
import '../../data/models/utilisateur_model.dart';
import '../../data/repositories/utilisateur_repository.dart';
import '../widgets/user_widgets.dart';

class AffectationPage extends StatefulWidget {
  final UtilisateurModel patient;

  const AffectationPage({super.key, required this.patient});

  @override
  State<AffectationPage> createState() => _AffectationPageState();
}

class _AffectationPageState extends State<AffectationPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  // Listes chargées pour les dropdowns
  List<UtilisateurModel> _medecins = [];
  List<UtilisateurModel> _familles = [];
  bool _loadingListes = false;

  // Sélections formulaire médecin
  String? _selectedMedecinId;

  // Sélections formulaire famille
  final TextEditingController _nomCtrl = TextEditingController();
  final TextEditingController _prenomCtrl = TextEditingController();
  String? _selectedLien;

  String? _selectedFamilleId;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _chargerListes();
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _prenomCtrl.dispose();
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _chargerListes() async {
    setState(() => _loadingListes = true);
    try {
      final repo = UtilisateurRepository();
      final m = await repo.listerMedecins();
      final f = await repo.listerFamille();
      if (mounted) {
        setState(() {
          _medecins = m;
          _familles = f;
        });
      }
    } catch (e) {
      if (mounted) showErrorSnack(context, 'Erreur de chargement: $e');
    }
    if (mounted) setState(() => _loadingListes = false);
  }

  void _affecterMedecin() {
    if (_selectedMedecinId == null) {
      showErrorSnack(context, 'Sélectionnez un médecin.');
      return;
    }
    context.read<UtilisateurBloc>().add(
      AffecterMedecin(
        patientId: widget.patient.id,
        medecinId: _selectedMedecinId!,
      ),
    );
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

  void _retirerMedecin(String medecinId) {
    showDialog(
      context: context,
      builder: (_) => DialogSuppression(
        titre: 'Retirer le médecin',
        message: 'Voulez-vous retirer ce médecin du patient ?',
        onConfirmer: () => context.read<UtilisateurBloc>().add(
          RetirerMedecin(patientId: widget.patient.id, medecinId: medecinId),
        ),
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
            _selectedMedecinId = null;
            _nomCtrl.clear();
            _prenomCtrl.clear();
            _selectedLien = null;
          });
          // Recharger le détail pour maj les listes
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
        backgroundColor: kBackground,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              size: 18,
              color: kTextPrimary,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Affectations',
                style: TextStyle(
                  color: kTextPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Text(
                widget.patient.nomComplet,
                style: const TextStyle(
                  color: kTextSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.normal,
                ),
              ),
            ],
          ),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(49),
            child: Column(
              children: [
                const Divider(height: 1, color: kBorderGray),
                TabBar(
                  controller: _tabCtrl,
                  indicatorColor: kPrimary,
                  labelColor: kPrimary,
                  unselectedLabelColor: kTextSecondary,
                  labelStyle: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  tabs: const [
                    Tab(
                      icon: Icon(Icons.medical_services_outlined, size: 16),
                      text: 'Médecins',
                    ),
                    Tab(
                      icon: Icon(Icons.family_restroom_outlined, size: 16),
                      text: 'Famille',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        body: _loadingListes
            ? const Center(child: CircularProgressIndicator(color: kPrimary))
            : TabBarView(
                controller: _tabCtrl,
                children: [
                  _TabMedecin(
                    medecins: _medecins,
                    patient: widget.patient,
                    selectedId: _selectedMedecinId,
                    onSelected: (id) => setState(() => _selectedMedecinId = id),
                    onAffecter: _affecterMedecin,
                    onRetirer: _retirerMedecin,
                  ),
                  _TabFamille(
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
                ],
              ),
      ),
    );
  }
}

// ── Tab Médecins ──────────────────────────────────────────────────────────────

class _TabMedecin extends StatelessWidget {
  final List<UtilisateurModel> medecins;
  final UtilisateurModel patient;
  final String? selectedId;
  final void Function(String?) onSelected;
  final VoidCallback onAffecter;
  final void Function(String) onRetirer;

  const _TabMedecin({
    required this.medecins,
    required this.patient,
    required this.selectedId,
    required this.onSelected,
    required this.onAffecter,
    required this.onRetirer,
  });

  // IDs déjà affectés
  Set<String> get _deja => patient.medecins.map((m) => m.id).toSet();

  @override
  Widget build(BuildContext context) {
    final disponibles = medecins.where((m) => !_deja.contains(m.id)).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Formulaire d'affectation ─────────────────────────────────────
          _SectionCard(
            titre: 'Affecter un médecin',
            icon: Icons.add_circle_outline,
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedId,
                  hint: const Text(
                    'Sélectionner un médecin',
                    style: TextStyle(fontSize: 14),
                  ),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(
                      Icons.medical_services_outlined,
                      size: 18,
                      color: kPrimary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kPrimary, width: 2),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 14,
                    ),
                  ),
                  items: disponibles
                      .map(
                        (m) => DropdownMenuItem(
                          value: m.id,
                          child: Text(
                            'Dr. ${m.nomComplet}',
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onSelected,
                ),
                const SizedBox(height: 14),
                BoutonPrincipal(
                  label: 'Affecter ce médecin',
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

          // ── Liste des médecins affectés ──────────────────────────────────
          _SectionCard(
            titre: 'Médecins affectés (${patient.medecins.length})',
            icon: Icons.people_outline,
            child: patient.medecins.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(16),
                    child: Center(
                      child: Text(
                        'Aucun médecin affecté',
                        style: TextStyle(color: kTextSecondary, fontSize: 13),
                      ),
                    ),
                  )
                : Column(
                    children: patient.medecins
                        .map(
                          (m) => _AffectationTile(
                            nom: 'Dr. ${m.nomComplet}',
                            email: m.email,
                            icon: Icons.medical_services_outlined,
                            color: const Color(0xFF2563EB),
                            onRetirer: () => onRetirer(m.id),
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

// ── Tab Famille ───────────────────────────────────────────────────────────────

class _TabFamille extends StatelessWidget {
  final List<UtilisateurModel> familles;
  final UtilisateurModel patient;
  final TextEditingController nomCtrl;
  final TextEditingController prenomCtrl;
  final String? selectedLien;
  final void Function(String?) onLien;
  final VoidCallback onAffecter;
  final void Function(String) onRetirer;

  // Ajout du selectedFamilleId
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
                // Dropdown famille au lieu de nom/prénom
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
                      color: Color(0xFF7C3AED),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kPrimary, width: 2),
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

                // Dropdown lien de parenté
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
                      color: kTextSecondary,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kBorderGray),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: kPrimary, width: 2),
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
                        style: TextStyle(color: kTextSecondary, fontSize: 13),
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
                            color: const Color(0xFF7C3AED),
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

// ── Widgets internes ──────────────────────────────────────────────────────────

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
        border: Border.all(color: kBorderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Icon(icon, size: 16, color: kPrimary),
                const SizedBox(width: 8),
                Text(
                  titre,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: kTextPrimary,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: kBorderGray),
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
                    color: kTextPrimary,
                  ),
                ),
                Text(
                  subtitle ?? email,
                  style: const TextStyle(fontSize: 11, color: kTextSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.remove_circle_outline,
              color: kDanger,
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
