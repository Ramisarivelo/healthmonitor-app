// mobile_flutter/lib/features/dashboard/presentation/pages/dashboard_page.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../alertes_intelligentes/presentation/pages/alerte_list_page.dart';
import '../../../patient/presentation/bloc/patient_bloc.dart';
import '../../../patient/presentation/bloc/patient_event.dart';
import '../../../patient/presentation/bloc/patient_state.dart';
import '../../../patient/data/models/patient_dashboard_model.dart';
import '../../../patient/presentation/pages/patient_history_page.dart';
import '../../../patient/presentation/pages/add_vital_sign_page.dart';
import '../../../patient/presentation/pages/patient_alerts_page.dart';
import '../../../patient/presentation/pages/patient_settings_page.dart';
import '../../../patient/presentation/pages/edit_patient_profile_page.dart';
import '../../../patient/presentation/pages/patient_recherche_medecin_page.dart';
import '../../../profil_medical/presentation/pages/profil_medical_page.dart';
import '../../../rapports/presentation/pages/rapports_page.dart';
import '../../../parametres_vitaux/presentation/pages/parametres_vitaux_page.dart';
import '../../../notifications/presentation/pages/historique_page.dart';
import '../../../notifications/presentation/pages/configuration_page.dart';
import '../../../users/famille/presentation/pages/affectation_famille_page.dart';
import '../../../users/medecin/presentation/pages/affectation_page.dart';
import '../../../users/medecin/data/repositories/utilisateur_repository.dart';
import '../../../users/medecin/presentation/bloc/utilisateur_bloc.dart';
import '../../../recommandations/presentation/pages/recommandation_list_page.dart';
import '../../../../injection_container.dart';
import '../../../auth/presentation/widgets/photo_profil_picker.dart';
// import '../../../shared/widgets/contact_button.dart';

// ✅ NOUVEAU : Import pour la messagerie
import '../../../messaging/presentation/pages/conversation_list_page.dart';

class DashboardPage extends StatelessWidget {
  final UserModel user;

  const DashboardPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PatientBloc>()..add(const FetchDashboard()),
      child: _DashboardView(user: user),
    );
  }
}

class _DashboardView extends StatefulWidget {
  final UserModel user;
  const _DashboardView({required this.user});

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  int _currentIndex = 0;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) {
        context.read<PatientBloc>().add(const RefreshDashboard());
      }
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        // navigation gérée dans main.dart
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildHomeTab(),
            _buildVitalsTab(),
            _buildAlertsTab(),
            _buildProfileTab(),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(),
      ),
    );
  }

  // ── AppBar dynamique ───────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(10.0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            'assets/images/logo.png',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: BoxDecoration(
                gradient: AppColors.primaryGradient,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.monitor_heart_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bonjour, ${widget.user.prenom} 👋',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            widget.user.roleLabel,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.normal,
            ),
          ),
        ],
      ),
      actions: [
        // ✅ NOUVEAU : Bouton Messages
        IconButton(
          icon: const Icon(
            Icons.message_outlined,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ConversationListPage()),
          ),
          tooltip: 'Messages',
        ),
        // Badge notifications
        BlocBuilder<PatientBloc, PatientState>(
          builder: (context, state) {
            int nbNotifs = 0;
            if (state is PatientDashboardLoaded) {
              nbNotifs = state.dashboardData.notificationsNonLues;
            }
            return Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.notifications_outlined,
                    color: AppColors.textPrimary,
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const PatientAlertsPage(),
                    ),
                  ),
                ),
                if (nbNotifs > 0)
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
                        nbNotifs > 9 ? '9+' : '$nbNotifs',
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
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () => setState(() => _currentIndex = 3),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primaryContainer,
              child: Text(
                '${widget.user.prenom[0]}${widget.user.nom[0]}'.toUpperCase(),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Bottom Nav ─────────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    return BlocBuilder<PatientBloc, PatientState>(
      builder: (context, state) {
        int nbAlertes = 0;
        if (state is PatientDashboardLoaded) {
          nbAlertes = state.dashboardData.nbAlertesCritiques;
        }
        return NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          backgroundColor: Colors.white,
          indicatorColor: AppColors.primaryContainer,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.dashboard_outlined),
              selectedIcon: Icon(
                Icons.dashboard_rounded,
                color: AppColors.primary,
              ),
              label: 'Tableau de bord',
            ),
            const NavigationDestination(
              icon: Icon(Icons.monitor_heart_outlined),
              selectedIcon: Icon(
                Icons.monitor_heart_rounded,
                color: AppColors.primary,
              ),
              label: 'Constantes',
            ),
            NavigationDestination(
              icon: nbAlertes > 0
                  ? Badge(
                      label: Text('$nbAlertes'),
                      child: const Icon(Icons.notifications_outlined),
                    )
                  : const Icon(Icons.notifications_outlined),
              selectedIcon: const Icon(
                Icons.notifications_rounded,
                color: AppColors.primary,
              ),
              label: 'Alertes',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(
                Icons.person_rounded,
                color: AppColors.primary,
              ),
              label: 'Profil',
            ),
          ],
        );
      },
    );
  }

  // ── Onglet Accueil ─────────────────────────────────────────────────────────

  Widget _buildHomeTab() {
    return BlocConsumer<PatientBloc, PatientState>(
      listener: (context, state) {
        if (state is PatientError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is PatientLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        PatientDashboardModel? dashboard;
        if (state is PatientDashboardLoaded) {
          dashboard = state.dashboardData;
        }

        return RefreshIndicator(
          onRefresh: () async =>
              context.read<PatientBloc>().add(const RefreshDashboard()),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Score santé ──────────────────────────────────────────
                _ScoreSanteCard(dashboard: dashboard),
                const SizedBox(height: 20),

                // ── Alerte critique (si urgences actives) ────────────────
                if (dashboard != null && dashboard.nbAlertesCritiques > 0)
                  _AlerteBannerCard(
                    nbUrgences: dashboard.nbAlertesCritiques,
                    onTap: () => setState(() => _currentIndex = 2),
                  ),
                if (dashboard != null && dashboard.nbAlertesCritiques > 0)
                  const SizedBox(height: 16),

                // ── Demandes famille en attente ───────────────────────────
                if (dashboard != null && dashboard.demandesFamille.isNotEmpty)
                  ...dashboard.demandesFamille.map(
                    (demande) => Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryContainer.withValues(
                          alpha: 0.3,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.family_restroom,
                                color: AppColors.primary,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Nouvelle demande de suivi',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${demande['prenom']} ${demande['nom']} (Lien: ${demande['lien_parente']}) souhaite suivre votre état de santé.',
                            style: const TextStyle(fontSize: 13),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    context.read<PatientBloc>().add(
                                      RepondreDemandeFamille(
                                        familleId: demande['famille_id'],
                                        accepter: false,
                                      ),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                  ),
                                  child: const Text('Refuser'),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: () {
                                    context.read<PatientBloc>().add(
                                      RepondreDemandeFamille(
                                        familleId: demande['famille_id'],
                                        accepter: true,
                                      ),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                  ),
                                  child: const Text('Accepter'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                // ── Dernières constantes ───────────────────────────────────
                Text(
                  'Dernières constantes',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _VitalesGrid(dashboard: dashboard),

                const SizedBox(height: 20),

                // ── Actions rapides ──────────────────────────────────────
                Text(
                  'Actions rapides',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _buildQuickActions(),

                const SizedBox(height: 20),

                // ── Menu santé ───────────────────────────────────────────
                Text(
                  'Mon espace santé',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                _buildHealthMenu(),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _QuickActionButton(
            icon: Icons.add_circle_outline_rounded,
            label: 'Mesure',
            color: AppColors.primary,
            onTap: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const AddVitalSignPage()),
              );
              if (!mounted) return;
              if (result == true) {
                context.read<PatientBloc>().add(const RefreshDashboard());
              }
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.history_rounded,
            label: 'Historique',
            color: AppColors.ai,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PatientHistoryPage()),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.share_rounded,
            label: 'Rapport',
            color: AppColors.success,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RapportsPage(patientId: widget.user.id),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _QuickActionButton(
            icon: Icons.local_hospital_outlined,
            label: 'Médecin',
            color: AppColors.warning,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const PatientRechercheMedecinPage(),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── MENU « MON ESPACE SANTÉ » ──────────────────────────────────────────

  Widget _buildHealthMenu() {
    final items = [
      _MenuEntry(
        icon: Icons.monitor_heart_outlined,
        label: 'Mes constantes vitales',
        subtitle: 'Voir et gérer vos paramètres',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ParametresVitauxPage(patientId: widget.user.id),
          ),
        ),
      ),
      _MenuEntry(
        icon: Icons.medical_information_outlined,
        label: 'Mon profil médical',
        subtitle: 'Antécédents, médicaments, allergies',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfilMedicalPage(utilisateurId: widget.user.id),
          ),
        ),
      ),
      // ✅ NOUVEAU : Messages (placé avant les recommandations pour plus de visibilité)
      _MenuEntry(
        icon: Icons.message_outlined,
        label: 'Mes messages',
        subtitle: 'Discuter avec votre médecin',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const ConversationListPage()),
        ),
      ),
      _MenuEntry(
        icon: Icons.assignment_outlined,
        label: 'Mes recommandations',
        subtitle: 'Recommandations de votre médecin',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const RecommandationListPage(isMedecin: false),
          ),
        ),
      ),
      _MenuEntry(
        icon: Icons.notifications_outlined,
        label: 'Mes alertes',
        subtitle: 'Consulter toutes vos alertes',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PatientAlertsPage()),
        ),
      ),
      _MenuEntry(
        icon: Icons.bar_chart_rounded,
        label: 'Mes rapports',
        subtitle: 'PDF et historiques exportables',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RapportsPage(patientId: widget.user.id),
          ),
        ),
      ),
    ];

    return Column(
      children: items
          .map(
            (e) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              child: ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(e.icon, color: AppColors.primary, size: 22),
                ),
                title: Text(
                  e.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  e.subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right,
                  color: AppColors.textTertiary,
                ),
                onTap: e.onTap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── Onglet Constantes ──────────────────────────────────────────────────────

  Widget _buildVitalsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: () async {
              final result = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (_) => const AddVitalSignPage()),
              );
              if (!mounted) return;
              if (result == true) {
                context.read<PatientBloc>().add(const RefreshDashboard());
              }
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('Ajouter une mesure'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildVitalSection(
                'Paramètres vitaux',
                Icons.monitor_heart_outlined,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ParametresVitauxPage(patientId: widget.user.id),
                  ),
                ),
              ),
              _buildVitalSection(
                'Historique complet',
                Icons.history_rounded,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PatientHistoryPage()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVitalSection(String title, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.textTertiary,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  // ── Onglet Alertes ─────────────────────────────────────────────────────────

  Widget _buildAlertsTab() {
    return BlocBuilder<PatientBloc, PatientState>(
      builder: (context, state) {
        int nbCritiques = 0;
        if (state is PatientDashboardLoaded) {
          nbCritiques = state.dashboardData.nbAlertesCritiques;
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _buildAlertNav(
                      'Alertes intelligentes',
                      Icons.smart_toy_outlined,
                      AppColors.ai,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AlerteListPage(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildAlertNav(
                      'Mes alertes${nbCritiques > 0 ? ' ($nbCritiques)' : ''}',
                      Icons.notifications_active_outlined,
                      AppColors.warning,
                      () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PatientAlertsPage(),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildAlertNav(
                'Historique notifications',
                Icons.history_rounded,
                AppColors.primary,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => HistoriqueNotificationPage(
                      utilisateurId: widget.user.id,
                    ),
                  ),
                ),
              ),
            ),
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline_rounded,
                      size: 64,
                      color: AppColors.success,
                    ),
                    SizedBox(height: 16),
                    Text(
                      'Aucune alerte active',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Tout va bien pour le moment.',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAlertNav(
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Icon(Icons.chevron_right, color: color, size: 18),
          ],
        ),
      ),
    );
  }

  // ── Onglet Profil ──────────────────────────────────────────────────────────

  Widget _buildProfileTab() {
    return BlocBuilder<PatientBloc, PatientState>(
      builder: (context, state) {
        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              PhotoProfilPicker(
                userId: widget.user.id,
                currentPhotoUrl: widget.user.photoProfil,
                onPhotoUpdated: () {
                  context.read<AuthBloc>().add(const CheckAuthStatus());
                },
              ),
              const SizedBox(height: 16),

              Text(
                widget.user.nomComplet,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  widget.user.roleLabel,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.user.email,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),

              // ── Menu du profil ────────────────────────────────────────────────
              _ProfileMenuItem(
                icon: Icons.person_outline,
                label: 'Informations personnelles',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const EditPatientProfilePage(),
                  ),
                ),
              ),
              _ProfileMenuItem(
                icon: Icons.medical_information_outlined,
                label: 'Profil médical',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ProfilMedicalPage(utilisateurId: widget.user.id),
                  ),
                ),
              ),
              _ProfileMenuItem(
                icon: Icons.monitor_heart_outlined,
                label: 'Mes constantes vitales',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        ParametresVitauxPage(patientId: widget.user.id),
                  ),
                ),
              ),
              _ProfileMenuItem(
                icon: Icons.bar_chart_rounded,
                label: 'Mes rapports',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => RapportsPage(patientId: widget.user.id),
                  ),
                ),
              ),
              // ✅ NOUVEAU : Messages dans le menu du profil
              _ProfileMenuItem(
                icon: Icons.message_outlined,
                label: 'Mes messages',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ConversationListPage(),
                  ),
                ),
              ),
              _ProfileMenuItem(
                icon: Icons.notifications_outlined,
                label: 'Configuration notifications',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ConfigurationNotificationPage(),
                  ),
                ),
              ),
              _ProfileMenuItem(
                icon: Icons.family_restroom,
                label: 'Affecter à une famille',
                onTap: _ouvrirAffectationFamille,
              ),
              _ProfileMenuItem(
                icon: Icons.medical_services_outlined,
                label: 'Affecter un médecin',
                onTap: _ouvrirAffectationMedecin,
              ),
              _ProfileMenuItem(
                icon: Icons.settings_outlined,
                label: 'Paramètres',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PatientSettingsPage(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _showLogoutDialog,
                icon: const Icon(Icons.logout_rounded),
                label: const Text('Se déconnecter'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.danger,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Actions profil ─────────────────────────────────────────────────────────

  Future<void> _ouvrirAffectationFamille() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final patient = await UtilisateurRepository().getUtilisateur(
        widget.user.id,
      );
      if (mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => BlocProvider(
              create: (_) => sl<UtilisateurBloc>(),
              child: AffectationFamillePage(patient: patient),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors du chargement')),
        );
      }
    }
  }

  Future<void> _ouvrirAffectationMedecin() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );
      final patient = await UtilisateurRepository().getUtilisateur(
        widget.user.id,
      );
      if (mounted) {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (ctx) => BlocProvider(
              create: (_) => sl<UtilisateurBloc>(),
              child: AffectationPage(patient: patient),
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur lors du chargement')),
        );
      }
    }
  }

  void _showLogoutDialog() {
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
            onPressed: () {
              Navigator.pop(ctx);
              context.read<AuthBloc>().add(const LogoutRequested());
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// WIDGETS INTERNES
// ═══════════════════════════════════════════════════════════════════════════════

// ── Score santé ────────────────────────────────────────────────────────────

class _ScoreSanteCard extends StatelessWidget {
  final PatientDashboardModel? dashboard;
  const _ScoreSanteCard({this.dashboard});

  String get _etatLabel {
    final score = dashboard?.scoreSante ?? 0;
    if (score >= 80) return 'Très bon état';
    if (score >= 60) return 'Bon état';
    if (score >= 40) return 'Attention requise';
    return 'Suivi nécessaire';
  }

  @override
  Widget build(BuildContext context) {
    final score = dashboard?.scoreSante ?? 0;
    final isLoading = dashboard == null;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Score Santé Global',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 8),
                isLoading
                    ? const SizedBox(
                        height: 42,
                        width: 42,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$score',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 42,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text(
                            '/100',
                            style: TextStyle(
                              color: Colors.white60,
                              fontSize: 18,
                            ),
                          ),
                        ],
                      ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isLoading ? 'Chargement…' : _etatLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.favorite_rounded, color: Colors.white30, size: 80),
        ],
      ),
    );
  }
}

// ── Bannière alerte critique ────────────────────────────────────────────────

class _AlerteBannerCard extends StatelessWidget {
  final int nbUrgences;
  final VoidCallback onTap;
  const _AlerteBannerCard({required this.nbUrgences, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.dangerLight,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_rounded, color: AppColors.danger, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '$nbUrgences alerte${nbUrgences > 1 ? 's' : ''} urgente${nbUrgences > 1 ? 's' : ''} en attente',
                style: const TextStyle(
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.danger, size: 20),
          ],
        ),
      ),
    );
  }
}

// ── Grille constantes vitales ───────────────────────────────────────────────

class _VitalesGrid extends StatelessWidget {
  final PatientDashboardModel? dashboard;
  const _VitalesGrid({this.dashboard});

  @override
  Widget build(BuildContext context) {
    final vitals = [
      const _VitalDef(
        'frequence_cardiaque',
        'Fréquence cardiaque',
        Icons.favorite_rounded,
        'bpm',
      ),
      const _VitalDef(
        'tension_arterielle',
        'Tension artérielle',
        Icons.speed_rounded,
        'mmHg',
      ),
      const _VitalDef(
        'temperature',
        'Température',
        Icons.thermostat_rounded,
        '°C',
      ),
      const _VitalDef('spo2', 'Saturation O₂', Icons.air_rounded, '%'),
      const _VitalDef(
        'glycemie',
        'Glycémie',
        Icons.water_drop_rounded,
        'mmol/L',
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.4,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      children: vitals.map((def) {
        final mesure = dashboard?.dernieresMesures[def.type];
        return _VitalCard(
          label: def.label,
          value: mesure?.valeurAffichee ?? '—',
          unit: mesure?.unite ?? def.defaultUnit,
          icon: def.icon,
          status: mesure?.niveauAlerte ?? 'normal',
          isLoading: dashboard == null,
        );
      }).toList(),
    );
  }
}

class _VitalDef {
  final String type;
  final String label;
  final IconData icon;
  final String defaultUnit;
  const _VitalDef(this.type, this.label, this.icon, this.defaultUnit);
}

class _VitalCard extends StatelessWidget {
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final String status;
  final bool isLoading;

  const _VitalCard({
    required this.label,
    required this.value,
    required this.unit,
    required this.icon,
    required this.status,
    this.isLoading = false,
  });

  Color get _statusColor {
    switch (status) {
      case 'warning':
        return AppColors.warning;
      case 'urgent':
        return AppColors.danger;
      default:
        return AppColors.success;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: _statusColor, size: 20),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: _statusColor,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              isLoading
                  ? Container(
                      height: 20,
                      width: 50,
                      decoration: BoxDecoration(
                        color: AppColors.borderLight,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          value,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          unit,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── Quick action ───────────────────────────────────────────────────────────

class _QuickActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Profile menu item ───────────────────────────────────────────────────────

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.primary, size: 22),
        title: Text(label, style: const TextStyle(fontSize: 14)),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.textTertiary,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

// ── Menu entry ──────────────────────────────────────────────────────────────

class _MenuEntry {
  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  const _MenuEntry({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });
}
