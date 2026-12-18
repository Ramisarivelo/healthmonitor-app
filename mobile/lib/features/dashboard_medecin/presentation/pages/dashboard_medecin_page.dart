// mobile_flutter/lib/features/dashboard_medecin/presentation/pages/dashboard_medecin_page.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../notifications/presentation/pages/historique_page.dart';
import '../../../notifications/presentation/pages/configuration_page.dart';
import '../../../alertes_intelligentes/presentation/pages/alerte_list_page.dart';
import '../../../rapports/presentation/pages/rapports_page.dart';
import '../../../users/medecin/presentation/pages/utilisateur_list_page.dart';
import '../../../recommandations/presentation/pages/recommandation_list_page.dart';
// ── NOUVEL IMPORT POUR LA MESSAGERIE ───────────────────────────────────────
import '../../../messaging/presentation/pages/conversation_list_page.dart';
// ── NOUVEL IMPORT POUR LE PHOTO PROFILE PICKER ────────────────────────────
import '../../../auth/presentation/widgets/photo_profil_picker.dart';

import '../../data/models/dashboard_medecin_models.dart';
import '../bloc/dashboard_medecin_bloc.dart';
import '../bloc/dashboard_medecin_event.dart';
import '../bloc/dashboard_medecin_state.dart';
import 'patient_detail_page.dart';
import 'ajuster_seuils_page.dart';
import 'demandes_affectation_page.dart';
import '../../../../injection_container.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE — fournit son propre BlocProvider
// ─────────────────────────────────────────────────────────────────────────────

class DashboardMedecinPage extends StatelessWidget {
  final UserModel user;

  const DashboardMedecinPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DashboardMedecinBloc>()..add(const LoadDashboard()),
      child: _DashboardMedecinView(user: user),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE INTERNE
// ─────────────────────────────────────────────────────────────────────────────

class _DashboardMedecinView extends StatefulWidget {
  final UserModel user;
  const _DashboardMedecinView({required this.user});

  @override
  State<_DashboardMedecinView> createState() => _DashboardMedecinViewState();
}

class _DashboardMedecinViewState extends State<_DashboardMedecinView> {
  int _tabIndex = 0;
  Timer? _refreshTimer;

  // Recherche patients (debounce 400 ms)
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  // Thème médecin — vert teal médical
  static const Color _teal = Color(0xFF0D9488);
  static const Color _tealDark = Color(0xFF0F766E);
  static const Color _tealLight = Color(0xFFCCFBF1);
  static const Color _tealBg = Color(0xFFF0FDFA);

  @override
  void initState() {
    super.initState();
    // Auto-refresh toutes les 5 minutes
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) {
        context.read<DashboardMedecinBloc>().add(const RefreshDashboard());
      }
    });

    _searchCtrl.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        context.read<DashboardMedecinBloc>().add(
          SearchPatients(_searchCtrl.text),
        );
      }
    });
  }

  // ── Build principal ────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (ctx, state) {
        // La navigation logout est gérée dans main.dart
      },
      child: Scaffold(
        backgroundColor: _tealBg,
        appBar: _buildAppBar(),
        body: BlocConsumer<DashboardMedecinBloc, DashboardMedecinState>(
          listener: (ctx, state) {
            if (state is DashboardMedecinError) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: AppColors.danger,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            } else if (state is DashboardMedecinSuccess) {
              ScaffoldMessenger.of(ctx).showSnackBar(
                SnackBar(
                  content: Text(state.message),
                  backgroundColor: _teal,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (ctx, state) {
            return IndexedStack(
              index: _tabIndex,
              children: [
                _buildPatientsTab(state),
                _buildAlertesTab(state),
                _buildOutilsTab(state),
                _buildProfilTab(),
              ],
            );
          },
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  // ── AppBar ─────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: _tealDark,
      foregroundColor: Colors.white,
      elevation: 0,
      titleSpacing: 12,
      leading: Padding(
        padding: const EdgeInsets.all(10),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(
            Icons.medical_services_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Dr. ${widget.user.prenom} ${widget.user.nom}',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const Text(
            'Médecin — tableau de bord',
            style: TextStyle(fontSize: 11, color: Colors.white70),
          ),
        ],
      ),
      actions: [
        // ✅ NOUVEAU : Bouton Messages
        IconButton(
          icon: const Icon(Icons.message_outlined, color: Colors.white),
          tooltip: 'Messages',
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ConversationListPage()),
          ),
        ),
        // Badge alertes urgentes
        BlocBuilder<DashboardMedecinBloc, DashboardMedecinState>(
          builder: (ctx, state) {
            int nb = 0;
            if (state is DashboardMedecinLoaded) {
              nb = state.statistiques.urgencesActives;
            }
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  tooltip: 'Notifications',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HistoriqueNotificationPage(
                        utilisateurId: widget.user.id,
                      ),
                    ),
                  ),
                ),
                if (nb > 0)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppColors.danger,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        nb > 9 ? '9+' : '$nb',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: 'Rafraîchir',
          onPressed: () => context.read<DashboardMedecinBloc>().add(
            const RefreshDashboard(),
          ),
        ),
      ],
    );
  }

  // ── Bottom Nav ─────────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    return BlocBuilder<DashboardMedecinBloc, DashboardMedecinState>(
      builder: (ctx, state) {
        int nbDemandes = 0;
        if (state is DashboardMedecinLoaded) {
          nbDemandes = state.statistiques.demandesEnAttente;
        }

        return NavigationBar(
          selectedIndex: _tabIndex,
          onDestinationSelected: (i) {
            setState(() => _tabIndex = i);
            // Charger les données de l'onglet si nécessaire
            if (i == 1) {
              context.read<DashboardMedecinBloc>().add(const LoadAlertes());
            }
          },
          backgroundColor: Colors.white,
          indicatorColor: _tealLight,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people_rounded, color: _teal),
              label: 'Patients',
            ),
            const NavigationDestination(
              icon: Icon(Icons.warning_amber_outlined),
              selectedIcon: Icon(Icons.warning_amber_rounded, color: _teal),
              label: 'Alertes',
            ),
            NavigationDestination(
              icon: nbDemandes > 0
                  ? Badge(
                      label: Text('$nbDemandes'),
                      child: const Icon(Icons.medical_services_outlined),
                    )
                  : const Icon(Icons.medical_services_outlined),
              selectedIcon: const Icon(
                Icons.medical_services_rounded,
                color: _teal,
              ),
              label: 'Outils',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded, color: _teal),
              label: 'Profil',
            ),
          ],
        );
      },
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  ONGLET 0 — PATIENTS
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildPatientsTab(DashboardMedecinState state) {
    final isLoading = state is DashboardMedecinLoading;

    List<PatientResumeMedecin> patients = [];
    DashboardMedecinStatistiques? stats;

    if (state is DashboardMedecinLoaded) {
      patients = state.patients;
      stats = state.statistiques;
    }

    return RefreshIndicator(
      color: _teal,
      onRefresh: () async =>
          context.read<DashboardMedecinBloc>().add(const RefreshDashboard()),
      child: Column(
        children: [
          // Stats banner
          if (stats != null) _buildStatsBanner(stats),

          // Barre de recherche
          _buildSearchBar(),

          // Compteur
          if (!isLoading)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${patients.length} patient(s)',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  // Filtre urgences
                  if (stats != null && stats.patientsUrgence > 0)
                    _UrgenceBadge(nb: stats.patientsUrgence),
                ],
              ),
            ),

          // Liste / Loader
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : patients.isEmpty
                ? _buildEmptyPatients()
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                    itemCount: patients.length,
                    itemBuilder: (ctx, i) => _PatientCard(
                      patient: patients[i],
                      teal: _teal,
                      onTap: () => _openDetailPatient(patients[i]),
                      onSeuils: () => _openSeuils(patients[i].id),
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsBanner(DashboardMedecinStatistiques stats) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_tealDark, _teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _teal.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _StatItem(
            icon: Icons.people_rounded,
            value: '${stats.totalPatients}',
            label: 'Patients',
            color: Colors.white,
          ),
          _VerticalDivider(),
          _StatItem(
            icon: Icons.warning_rounded,
            value: '${stats.urgencesActives}',
            label: 'Urgences',
            color: Colors.orange[300]!,
          ),
          _VerticalDivider(),
          _StatItem(
            icon: Icons.trending_up_rounded,
            value: '${stats.observance.toStringAsFixed(0)}%',
            label: 'Observance',
            color: Colors.greenAccent[200]!,
          ),
          _VerticalDivider(),
          _StatItem(
            icon: Icons.inbox_rounded,
            value: '${stats.demandesEnAttente}',
            label: 'Demandes',
            color: Colors.lightBlue[200]!,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: TextField(
        controller: _searchCtrl,
        decoration: InputDecoration(
          hintText: 'Rechercher un patient…',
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
                    context.read<DashboardMedecinBloc>().add(
                      const SearchPatients(''),
                    );
                  },
                )
              : null,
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
            borderSide: const BorderSide(color: _teal, width: 1.5),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyPatients() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.people_outline, size: 72, color: _tealLight),
          const SizedBox(height: 16),
          const Text(
            'Aucun patient',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Vous n\'avez pas encore de patients assignés.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) =>
                        sl<DashboardMedecinBloc>()
                          ..add(const LoadDemandesAffectation()),
                    child: const DemandesAffectationPage(),
                  ),
                ),
              ).then((_) {
                if (mounted) {
                  context.read<DashboardMedecinBloc>().add(
                    const RefreshDashboard(),
                  );
                }
              });
            },
            icon: const Icon(Icons.person_add_alt_1_outlined),
            label: const Text('Voir les demandes d\'affectation'),
            style: OutlinedButton.styleFrom(foregroundColor: _teal),
          ),
        ],
      ),
    );
  }

  void _openDetailPatient(PatientResumeMedecin patient) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) =>
              sl<DashboardMedecinBloc>()..add(LoadDetailPatient(patient.id)),
          child: PatientDetailPage(patientId: patient.id),
        ),
      ),
    ).then((_) {
      // Rafraîchir après retour
      if (mounted) {
        context.read<DashboardMedecinBloc>().add(const RefreshDashboard());
      }
    });
  }

  void _openSeuils(String patientId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => sl<DashboardMedecinBloc>()..add(LoadSeuils(patientId)),
          child: AjusterSeuilsPage(patientId: patientId),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  ONGLET 1 — ALERTES
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildAlertesTab(DashboardMedecinState state) {
    return _AlertesTabContent(
      state: state,
      teal: _teal,
      userId: widget.user.id,
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  //  ONGLET 2 — OUTILS (VERSION FUSIONNÉE AVEC RECOMMANDATIONS ET MESSAGERIE)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildOutilsTab(DashboardMedecinState state) {
    int nbDemandes = 0;
    if (state is DashboardMedecinLoaded) {
      nbDemandes = state.statistiques.demandesEnAttente;
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _SectionHeader(
          title: 'Outils médicaux',
          icon: Icons.medical_services_outlined,
          color: _teal,
        ),
        const SizedBox(height: 12),

        // ── ✅ NOUVEAU : Messagerie ──────────────────────────────────────────
        _OutilCard(
          icon: Icons.message_outlined,
          color: Colors.purple,
          title: 'Messagerie',
          subtitle: 'Discuter avec vos patients',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ConversationListPage()),
          ),
        ),
        const SizedBox(height: 10),

        // ── Recommandations ──────────────────────────────────────────────────
        _OutilCard(
          icon: Icons.medical_information_outlined,
          color: Colors.teal,
          title: 'Recommandations',
          subtitle: 'Créer et gérer des recommandations pour vos patients',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const RecommandationListPage(isMedecin: true),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Demandes d'affectation (avec badge si en attente)
        _OutilCard(
          icon: Icons.person_add_alt_1_rounded,
          color: Colors.blue,
          title: 'Demandes d\'affectation',
          subtitle: nbDemandes > 0
              ? '$nbDemandes demande(s) en attente de validation'
              : 'Gérer les demandes de suivi des patients',
          badge: nbDemandes > 0 ? '$nbDemandes' : null,
          onTap: () =>
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BlocProvider(
                    create: (_) =>
                        sl<DashboardMedecinBloc>()
                          ..add(const LoadDemandesAffectation()),
                    child: const DemandesAffectationPage(),
                  ),
                ),
              ).then((_) {
                if (mounted) {
                  context.read<DashboardMedecinBloc>().add(
                    const RefreshDashboard(),
                  );
                }
              }),
        ),
        const SizedBox(height: 10),

        // Alertes intelligentes
        _OutilCard(
          icon: Icons.smart_toy_outlined,
          color: AppColors.ai,
          title: 'Alertes intelligentes',
          subtitle: 'Consulter toutes les alertes générées',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AlerteListPage()),
          ),
        ),
        const SizedBox(height: 10),

        // Rapports
        _OutilCard(
          icon: Icons.bar_chart_rounded,
          color: _teal,
          title: 'Rapports patients',
          subtitle: 'Générer et exporter des rapports médicaux',
          onTap: () {
            if (state is DashboardMedecinLoaded && state.patients.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      RapportsPage(patientId: state.patients.first.id),
                ),
              );
            } else {
              _showSnack('Sélectionnez un patient dans l\'onglet Patients');
            }
          },
        ),
        const SizedBox(height: 10),

        // Gestion utilisateurs
        _OutilCard(
          icon: Icons.manage_accounts_rounded,
          color: Colors.indigo,
          title: 'Gestion utilisateurs',
          subtitle: 'Voir et gérer les comptes patients',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const UtilisateurListPage(role: 'patient'),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Configuration notifications
        _OutilCard(
          icon: Icons.notifications_active_outlined,
          color: Colors.deepPurple,
          title: 'Mes notifications',
          subtitle: 'Paramétrer vos alertes et rappels',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ConfigurationNotificationPage(),
            ),
          ),
        ),
      ],
    );
  }

  DashboardMedecinState get state => context.read<DashboardMedecinBloc>().state;

  // ═══════════════════════════════════════════════════════════════════════════
  //  ONGLET 3 — PROFIL (MODIFIÉ AVEC PHOTO PROFILE PICKER ET MESSAGERIE)
  // ═══════════════════════════════════════════════════════════════════════════

  Widget _buildProfilTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // ── Photo de profil avec choix et upload ──────────────────────────
          PhotoProfilPicker(
            userId: widget.user.id,
            currentPhotoUrl: widget.user.photoProfil,
            onPhotoUpdated: () {
              // Recharger les informations de l'utilisateur
              context.read<AuthBloc>().add(const CheckAuthStatus());
            },
          ),
          const SizedBox(height: 14),

          Text(
            'Dr. ${widget.user.prenom} ${widget.user.nom}',
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            widget.user.email,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: _tealLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Médecin',
              style: TextStyle(
                color: _tealDark,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ✅ NOUVEAU : Menu Messages
          _ProfilMenuItem(
            icon: Icons.message_outlined,
            label: 'Messagerie',
            color: Colors.purple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ConversationListPage()),
            ),
          ),

          _ProfilMenuItem(
            icon: Icons.people_outline,
            label: 'Mes patients',
            color: _teal,
            onTap: () => setState(() => _tabIndex = 0),
          ),
          _ProfilMenuItem(
            icon: Icons.warning_amber_outlined,
            label: 'Alertes',
            color: AppColors.warning,
            onTap: () {
              setState(() => _tabIndex = 1);
              context.read<DashboardMedecinBloc>().add(const LoadAlertes());
            },
          ),
          _ProfilMenuItem(
            icon: Icons.person_add_alt_1_outlined,
            label: 'Demandes d\'affectation',
            color: Colors.blue,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => BlocProvider(
                  create: (_) =>
                      sl<DashboardMedecinBloc>()
                        ..add(const LoadDemandesAffectation()),
                  child: const DemandesAffectationPage(),
                ),
              ),
            ),
          ),
          _ProfilMenuItem(
            icon: Icons.bar_chart_rounded,
            label: 'Rapports',
            color: _teal,
            onTap: () {
              final s = context.read<DashboardMedecinBloc>().state;
              if (s is DashboardMedecinLoaded && s.patients.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        RapportsPage(patientId: s.patients.first.id),
                  ),
                );
              }
            },
          ),
          _ProfilMenuItem(
            icon: Icons.notifications_outlined,
            label: 'Notifications',
            color: Colors.deepPurple,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    HistoriqueNotificationPage(utilisateurId: widget.user.id),
              ),
            ),
          ),
          const SizedBox(height: 20),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _confirmLogout,
              icon: const Icon(Icons.logout_rounded),
              label: const Text('Se déconnecter'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // ── Helpers UI ─────────────────────────────────────────────────────────────

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Se déconnecter'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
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
              context.read<AuthBloc>().add(const LogoutRequested());
            },
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  ALERTES TAB — widget séparé pour lisibilité
// ═══════════════════════════════════════════════════════════════════════════

class _AlertesTabContent extends StatefulWidget {
  final DashboardMedecinState state;
  final Color teal;
  final String userId;

  const _AlertesTabContent({
    required this.state,
    required this.teal,
    required this.userId,
  });

  @override
  State<_AlertesTabContent> createState() => _AlertesTabContentState();
}

class _AlertesTabContentState extends State<_AlertesTabContent> {
  String? _filtreNiveau;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final isLoading = state is DashboardMedecinLoading;

    List<AlerteResumeMedecin> alertes = [];
    if (state is AlertesLoaded) {
      alertes = state.alertes;
    } else if (state is DashboardMedecinLoaded) {
      alertes = state.alertesUrgentes;
    }

    final filtered = _filtreNiveau == null
        ? alertes
        : alertes.where((a) => a.niveau == _filtreNiveau).toList();

    return Column(
      children: [
        // Filtres
        _buildFiltres(alertes),

        // Contenu
        Expanded(
          child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filtered.isEmpty
              ? _buildEmptyAlertes()
              : RefreshIndicator(
                  color: widget.teal,
                  onRefresh: () async => context
                      .read<DashboardMedecinBloc>()
                      .add(const LoadAlertes()),
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (ctx, i) => _AlerteCard(
                      alerte: filtered[i],
                      onTraiter: (action, note) =>
                          context.read<DashboardMedecinBloc>().add(
                            TraiterAlerte(
                              alerteId: filtered[i].id,
                              action: action,
                              note: note,
                            ),
                          ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildFiltres(List<AlerteResumeMedecin> alertes) {
    final nbUrgences = alertes.where((a) => a.niveau == 'urgence').length;
    final nbAvertissements = alertes
        .where((a) => a.niveau == 'avertissement')
        .length;

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          _FiltreChip(
            label: 'Toutes (${alertes.length})',
            selected: _filtreNiveau == null,
            color: widget.teal,
            onTap: () => setState(() => _filtreNiveau = null),
          ),
          const SizedBox(width: 8),
          _FiltreChip(
            label: 'Urgences ($nbUrgences)',
            selected: _filtreNiveau == 'urgence',
            color: AppColors.danger,
            onTap: () => setState(() => _filtreNiveau = 'urgence'),
          ),
          const SizedBox(width: 8),
          _FiltreChip(
            label: 'Attention ($nbAvertissements)',
            selected: _filtreNiveau == 'avertissement',
            color: AppColors.warning,
            onTap: () => setState(() => _filtreNiveau = 'avertissement'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyAlertes() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            size: 72,
            color: widget.teal.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          const Text(
            'Aucune alerte active',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Tous vos patients sont stables.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () =>
                context.read<DashboardMedecinBloc>().add(const LoadAlertes()),
            icon: const Icon(Icons.refresh),
            label: const Text('Actualiser'),
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.teal,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  WIDGETS ATOMIQUES
// ═══════════════════════════════════════════════════════════════════════════

class _PatientCard extends StatelessWidget {
  final PatientResumeMedecin patient;
  final Color teal;
  final VoidCallback onTap;
  final VoidCallback onSeuils;

  const _PatientCard({
    required this.patient,
    required this.teal,
    required this.onTap,
    required this.onSeuils,
  });

  Color get _statutColor {
    switch (patient.statutSurveillance) {
      case 'critique':
        return AppColors.danger;
      case 'attention':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: patient.hasUrgence
              ? AppColors.danger.withValues(alpha: 0.4)
              : patient.hasAlerte
              ? AppColors.warning.withValues(alpha: 0.3)
              : const Color(0xFFE5E7EB),
          width: patient.hasUrgence ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Avatar
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: _statutColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    patient.initialesBadge,
                    style: TextStyle(
                      color: _statutColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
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
                      patient.nomComplet,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _statutColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          _statutLabel(patient.statutSurveillance),
                          style: TextStyle(
                            color: _statutColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (patient.scoreSante != null) ...[
                          const Text(
                            ' · ',
                            style: TextStyle(color: AppColors.textTertiary),
                          ),
                          Text(
                            'Score ${patient.scoreSante}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (patient.derniereMesureAt != null)
                      Text(
                        'Dernière mesure : ${_formatDate(patient.derniereMesureAt!)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),

              // Droite : badge alertes + actions
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (patient.hasUrgence)
                    _AlerteBadge(
                      nb: patient.nbUrgences,
                      color: AppColors.danger,
                      label: 'urgence',
                    )
                  else if (patient.hasAlerte)
                    _AlerteBadge(
                      nb: patient.nbAlertesActives,
                      color: AppColors.warning,
                      label: 'alerte',
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _MiniAction(
                        icon: Icons.tune_rounded,
                        tooltip: 'Ajuster seuils',
                        color: teal,
                        onTap: onSeuils,
                      ),
                      const SizedBox(width: 4),
                      _MiniAction(
                        icon: Icons.chevron_right,
                        tooltip: 'Voir détail',
                        color: teal,
                        onTap: onTap,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _statutLabel(String s) {
    switch (s) {
      case 'critique':
        return 'Critique';
      case 'attention':
        return 'Attention';
      default:
        return 'Stable';
    }
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'il y a ${diff.inHours}h';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
  }
}

class _AlerteBadge extends StatelessWidget {
  final int nb;
  final Color color;
  final String label;
  const _AlerteBadge({
    required this.nb,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$nb $label${nb > 1 ? 's' : ''}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _MiniAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final Color color;
  final VoidCallback onTap;

  const _MiniAction({
    required this.icon,
    required this.tooltip,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Icon(icon, size: 20, color: color),
        ),
      ),
    );
  }
}

class _AlerteCard extends StatelessWidget {
  final AlerteResumeMedecin alerte;
  final void Function(String action, String? note) onTraiter;

  const _AlerteCard({required this.alerte, required this.onTraiter});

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

  @override
  Widget build(BuildContext context) {
    final date = alerte.createdAt.toLocal();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _color.withValues(alpha: 0.35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  alerte.niveau == 'urgence'
                      ? Icons.error_rounded
                      : Icons.warning_amber_rounded,
                  color: _color,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      alerte.patientNom,
                      style: const TextStyle(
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  alerte.niveauLabel,
                  style: TextStyle(
                    color: _color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Message
          Text(
            alerte.message,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),

          // Statut
          const SizedBox(height: 8),
          Text(
            'Statut : ${alerte.statutLabel}',
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
              fontStyle: FontStyle.italic,
            ),
          ),

          // Actions (si non traitée)
          if (!alerte.isTraitee) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => onTraiter('acquitter', null),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: const Text(
                      'Acquitter',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.success,
                      side: BorderSide(
                        color: AppColors.success.withValues(alpha: 0.5),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showResoudreDialog(context),
                    icon: const Icon(Icons.done_all_rounded, size: 16),
                    label: const Text(
                      'Résoudre',
                      style: TextStyle(fontSize: 12),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _color,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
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

  void _showResoudreDialog(BuildContext context) {
    final noteCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Résoudre l\'alerte'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Ajoutez une note de résolution (optionnel) :'),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Ex : Tension normalisée après traitement…',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onTraiter(
                'resoudre',
                noteCtrl.text.trim().isEmpty ? null : noteCtrl.text,
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _color,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );
  }
}

// ── Widgets utilitaires partagés ─────────────────────────────────────────────

class _StatItem extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: 22),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.75),
            fontSize: 11,
          ),
        ),
      ],
    );
  }
}

class _VerticalDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(height: 40, width: 1, color: Colors.white24);
  }
}

class _UrgenceBadge extends StatelessWidget {
  final int nb;
  const _UrgenceBadge({required this.nb});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.warning_rounded, color: AppColors.danger, size: 13),
          const SizedBox(width: 4),
          Text(
            '$nb en urgence',
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _SectionHeader({
    required this.title,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: color,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    );
  }
}

class _OutilCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final String? badge;
  final VoidCallback onTap;

  const _OutilCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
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
            if (badge != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge!,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
          ],
        ),
      ),
    );
  }
}

class _FiltreChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _FiltreChip({
    required this.label,
    required this.selected,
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
          color: selected ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: selected ? color : const Color(0xFFD1D5DB)),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: selected ? color : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _ProfilMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ProfilMenuItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: ListTile(
        leading: Icon(icon, color: color, size: 22),
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: const Icon(Icons.chevron_right, color: Color(0xFF9CA3AF)),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
