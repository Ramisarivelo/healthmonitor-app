import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../injection_container.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../alertes_intelligentes/presentation/pages/alerte_list_page.dart';
import '../../../notifications/presentation/pages/historique_page.dart';
import '../../../rapports/presentation/pages/rapports_page.dart';
import '../../../users/medecin/presentation/pages/medecin_list_page.dart';
import '../../../users/medecin/presentation/pages/utilisateur_list_page.dart';
import '../../../users/patient/presentation/pages/patient_list_page.dart';
import '../../presentation/pages/administration_page.dart';
import '../../presentation/pages/config_notifications_page.dart';
import '../../presentation/pages/config_securite_page.dart';
import '../../presentation/pages/logs_et_audit_page.dart';
import '../bloc/dashboard/admin_dashboard_bloc.dart';
import '../bloc/dashboard/admin_dashboard_event.dart';
import '../bloc/dashboard/admin_dashboard_state.dart';
import '../../domain/entities/admin_dashboard_entity.dart';
// ── NOUVEL IMPORT POUR LE PHOTO PROFILE PICKER ────────────────────────────
import '../../../auth/presentation/widgets/photo_profil_picker.dart';

class AdministrationDashboardPage extends StatefulWidget {
  final UserModel user;
  const AdministrationDashboardPage({super.key, required this.user});

  @override
  State<AdministrationDashboardPage> createState() =>
      _AdministrationDashboardPageState();
}

class _AdministrationDashboardPageState
    extends State<AdministrationDashboardPage> {
  int _currentIndex = 0;
  Timer? _refreshTimer;

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _navigate(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return BlocProvider<AdminDashboardBloc>(
      // Injecté via GetIt — aucune instanciation directe
      create: (_) => sl<AdminDashboardBloc>()..add(const LoadAdminDashboard()),
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          /* géré dans main.dart */
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(),
          body: Column(
            children: [
              Expanded(
                child: IndexedStack(
                  index: _currentIndex,
                  children: [
                    _buildDashboardTab(),
                    _buildUtilisateursTab(),
                    _buildSystemeTab(),
                    _buildProfilTab(),
                  ],
                ),
              ),
              NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: (i) => setState(() => _currentIndex = i),
                backgroundColor: Colors.white,
                indicatorColor: AppColors.primaryContainer,
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(
                      Icons.dashboard_rounded,
                      color: AppColors.primary,
                    ),
                    label: 'Dashboard',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.manage_accounts_outlined),
                    selectedIcon: Icon(
                      Icons.manage_accounts_rounded,
                      color: AppColors.primary,
                    ),
                    label: 'Utilisateurs',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.settings_outlined),
                    selectedIcon: Icon(
                      Icons.settings_rounded,
                      color: AppColors.primary,
                    ),
                    label: 'Système',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon: Icon(
                      Icons.person_rounded,
                      color: AppColors.primary,
                    ),
                    label: 'Profil',
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(10),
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
                Icons.admin_panel_settings_rounded,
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
        // Bouton de rafraîchissement manuel
        BlocBuilder<AdminDashboardBloc, AdminDashboardState>(
          builder: (context, state) {
            final isRefreshing =
                state is AdminDashboardLoaded && state.isRefreshing;
            return IconButton(
              icon: isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.textPrimary,
                    ),
              onPressed: isRefreshing
                  ? null
                  : () => context.read<AdminDashboardBloc>().add(
                      const RefreshAdminDashboard(),
                    ),
            );
          },
        ),
        IconButton(
          icon: const Icon(
            Icons.notifications_outlined,
            color: AppColors.textPrimary,
          ),
          onPressed: () => _navigate(
            HistoriqueNotificationPage(utilisateurId: widget.user.id),
          ),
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

  // ==========================================================================
  // ONGLET DASHBOARD — entièrement dynamique
  // ==========================================================================

  Widget _buildDashboardTab() {
    return BlocBuilder<AdminDashboardBloc, AdminDashboardState>(
      builder: (context, state) {
        if (state is AdminDashboardLoading) {
          return const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          );
        }

        if (state is AdminDashboardError) {
          return _buildErrorView(context, state.message);
        }

        if (state is AdminDashboardLoaded) {
          return _buildDashboardContent(context, state.dashboard);
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildErrorView(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: AppColors.textTertiary,
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.read<AdminDashboardBloc>().add(
                const LoadAdminDashboard(),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardContent(
    BuildContext context,
    AdminDashboardEntity data,
  ) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async {
        context.read<AdminDashboardBloc>().add(const RefreshAdminDashboard());
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildScoreBanner(data.scoreGlobal),
            const SizedBox(height: 20),
            _buildSectionTitle('Vue d\'ensemble'),
            const SizedBox(height: 12),
            _buildStatsGrid(data.utilisateurs, data.alertes),
            const SizedBox(height: 20),
            _buildSectionTitle('Accès rapides'),
            const SizedBox(height: 12),
            _buildQuickAccess(),
            const SizedBox(height: 20),
            _buildSectionTitle('Activité récente'),
            const SizedBox(height: 12),
            _buildRecentActivity(data.activitesRecentes),
            const SizedBox(height: 20),
            // Timestamp de la dernière mise à jour
            Center(
              child: Text(
                'Dernière mise à jour : ${_formatHeure(data.genereA)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Banner score global ────────────────────────────────────────────────────

  Widget _buildScoreBanner(ScoreGlobalEntity score) {
    // Convertit le hex du backend en Color Flutter
    final couleur = _hexToColor(score.couleurHex) ?? AppColors.primary;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: couleur,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: couleur.withValues(alpha: 0.3),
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
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${score.score}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      '/100',
                      style: TextStyle(color: Colors.white60, fontSize: 18),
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
                        score.label,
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
          const Icon(
            Icons.admin_panel_settings_rounded,
            color: Colors.white30,
            size: 80,
          ),
        ],
      ),
    );
  }

  // ── Grille de statistiques ─────────────────────────────────────────────────

  Widget _buildStatsGrid(
    CompteurUtilisateursEntity utilisateurs,
    CompteurAlertesEntity alertes,
  ) {
    final stats = [
      _StatCard(
        label: 'Utilisateurs',
        value: '${utilisateurs.total}',
        sousTitre: '+${utilisateurs.nouveaux7j} cette semaine',
        icon: Icons.people_rounded,
        color: AppColors.primary,
      ),
      _StatCard(
        label: 'Patients',
        value: '${utilisateurs.patients}',
        sousTitre: '${utilisateurs.actifs} actifs',
        icon: Icons.personal_injury_rounded,
        color: AppColors.success,
      ),
      _StatCard(
        label: 'Médecins',
        value: '${utilisateurs.medecins}',
        sousTitre: '',
        icon: Icons.medical_services_rounded,
        color: AppColors.ai,
      ),
      _StatCard(
        label: 'Alertes actives',
        value: '${alertes.totalActives}',
        sousTitre: '${alertes.critiques} critique(s)',
        icon: Icons.warning_rounded,
        color: alertes.critiques > 0 ? AppColors.danger : AppColors.warning,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.35,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: stats.map(_buildStatCard).toList(),
    );
  }

  Widget _buildStatCard(_StatCard data) {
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
              Icon(data.icon, color: data.color, size: 20),
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: data.color,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                data.value,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                data.label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
              if (data.sousTitre.isNotEmpty)
                Text(
                  data.sousTitre,
                  style: TextStyle(
                    fontSize: 10,
                    color: data.color.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Accès rapides (statique — navigation seulement) ────────────────────────

  Widget _buildQuickAccess() {
    final items = [
      _QuickItem(
        Icons.person_add_rounded,
        'Créer\nutilisateur',
        AppColors.primary,
        () => _navigate(const UtilisateurListPage(role: '')),
      ),
      _QuickItem(
        Icons.list_alt_rounded,
        'Logs\n& Audit',
        AppColors.warning,
        () => _navigate(const LogsEtAuditPage()),
      ),
      _QuickItem(
        Icons.security_rounded,
        'Sécurité',
        AppColors.danger,
        () => _navigate(const ConfigSecuritePage()),
      ),
      _QuickItem(
        Icons.notifications_active_rounded,
        'Notifs',
        AppColors.ai,
        () => _navigate(const ConfigNotificationsPage()),
      ),
    ];

    return Row(
      children: items
          .map(
            (item) => Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _QuickActionButton(
                  icon: item.icon,
                  label: item.label,
                  color: item.color,
                  onTap: item.onTap,
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── Activité récente — dynamique ───────────────────────────────────────────

  Widget _buildRecentActivity(List<ActiviteRecenteEntity> activites) {
    if (activites.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        alignment: Alignment.center,
        child: const Text(
          'Aucune activité récente.',
          style: TextStyle(color: AppColors.textTertiary, fontSize: 13),
        ),
      );
    }

    return Column(children: activites.map(_buildActivityRow).toList());
  }

  Widget _buildActivityRow(ActiviteRecenteEntity activite) {
    final (icon, color) = _iconPourSeverite(
      activite.severite,
      activite.categorie,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activite.libelle,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (activite.nomUtilisateur != null &&
                    activite.nomUtilisateur!.isNotEmpty)
                  Text(
                    activite.nomUtilisateur!,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            activite.tempsRelatif,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================================
  // ONGLET UTILISATEURS
  // ==========================================================================

  Widget _buildUtilisateursTab() {
    // Utilise les données du BLoC pour les badges de compteurs
    return BlocBuilder<AdminDashboardBloc, AdminDashboardState>(
      builder: (context, state) {
        final utilisateurs = state is AdminDashboardLoaded
            ? state.dashboard.utilisateurs
            : null;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionTitle('Gestion des utilisateurs'),
            const SizedBox(height: 12),
            _buildNavCard(
              icon: Icons.people_rounded,
              color: AppColors.primary,
              title: 'Tous les utilisateurs',
              subtitle: 'Liste complète, création, modification, suppression',
              badge: utilisateurs != null ? '${utilisateurs.total}' : null,
              isLoading: utilisateurs == null,
              onTap: () => _navigate(const UtilisateurListPage(role: '')),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.medical_services_rounded,
              color: AppColors.ai,
              title: 'Médecins',
              subtitle: 'Gérer les comptes et affectations médecins',
              badge: utilisateurs != null ? '${utilisateurs.medecins}' : null,
              isLoading: utilisateurs == null,
              onTap: () => _navigate(const MedecinListPage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.personal_injury_rounded,
              color: AppColors.primary,
              title: 'Patients',
              subtitle: 'Vue globale de tous les patients enregistrés',
              badge: utilisateurs != null ? '${utilisateurs.patients}' : null,
              isLoading: utilisateurs == null,
              onTap: () => _navigate(const PatientListPage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.family_restroom_rounded,
              color: AppColors.warning,
              title: 'Membres famille',
              subtitle: 'Comptes proches et liens patients',
              badge: utilisateurs != null ? '${utilisateurs.familles}' : null,
              isLoading: utilisateurs == null,
              onTap: () =>
                  _navigate(const UtilisateurListPage(role: 'famille')),
            ),
            const SizedBox(height: 20),
            _buildSectionTitle('Actions'),
            const SizedBox(height: 12),
            _buildActionButton(
              icon: Icons.person_add_rounded,
              label: 'Créer un nouvel utilisateur',
              color: AppColors.primary,
              onTap: () => _navigate(const UtilisateurListPage(role: '')),
            ),
            const SizedBox(height: 8),
            _buildActionButton(
              icon: Icons.swap_horiz_rounded,
              label: 'Changer le rôle d\'un utilisateur',
              color: AppColors.warning,
              onTap: () => _navigate(const UtilisateurListPage(role: '')),
            ),
            const SizedBox(height: 8),
            _buildActionButton(
              icon: Icons.block_rounded,
              label: 'Bloquer / Débloquer un compte',
              color: AppColors.danger,
              onTap: () => _navigate(const UtilisateurListPage(role: '')),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================================
  // ONGLET SYSTÈME
  // ==========================================================================

  Widget _buildSystemeTab() {
    return BlocBuilder<AdminDashboardBloc, AdminDashboardState>(
      builder: (context, state) {
        final alertes = state is AdminDashboardLoaded
            ? state.dashboard.alertes
            : null;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _buildSectionTitle('Configuration système'),
            const SizedBox(height: 12),
            _buildNavCard(
              icon: Icons.list_alt_rounded,
              color: AppColors.warning,
              title: 'Logs & Audit',
              subtitle: 'Journal d\'audit complet, traçabilité des actions',
              onTap: () => _navigate(const LogsEtAuditPage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.security_rounded,
              color: AppColors.danger,
              title: 'Paramètres de sécurité',
              subtitle: 'Politiques de mots de passe, 2FA, sessions',
              onTap: () => _navigate(const ConfigSecuritePage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.notifications_active_rounded,
              color: AppColors.ai,
              title: 'Configuration notifications',
              subtitle: 'Email, SMS, push — canaux et modèles',
              onTap: () => _navigate(const ConfigNotificationsPage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.warning_rounded,
              color: AppColors.warning,
              title: 'Alertes intelligentes',
              subtitle: 'Voir et gérer toutes les alertes système',
              badge: alertes != null && alertes.totalActives > 0
                  ? '${alertes.totalActives}'
                  : null,
              onTap: () => _navigate(const AlerteListPage()),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.bar_chart_rounded,
              color: AppColors.primary,
              title: 'Rapports globaux',
              subtitle:
                  'Statistiques et exports pour l\'ensemble de la plateforme',
              onTap: () => _navigate(
                const RapportsPage(
                  patientId: '00000000-0000-0000-0000-000000000000',
                ),
              ),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.history_rounded,
              color: AppColors.textSecondary,
              title: 'Historique notifications',
              subtitle: 'Toutes les notifications envoyées',
              onTap: () => _navigate(
                HistoriqueNotificationPage(utilisateurId: widget.user.id),
              ),
            ),
            const SizedBox(height: 10),
            _buildNavCard(
              icon: Icons.tune_rounded,
              color: AppColors.primary,
              title: 'Administration avancée',
              subtitle: 'Paramètres système globaux',
              onTap: () => _navigate(const AdministrationPage()),
            ),
          ],
        );
      },
    );
  }

  // ==========================================================================
  // ONGLET PROFIL — MODIFIÉ AVEC PHOTO PROFILE PICKER
  // ==========================================================================

  Widget _buildProfilTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // ── NOUVEAU : Photo de profil avec choix et upload ──────────────
          PhotoProfilPicker(
            userId: widget.user.id,
            currentPhotoUrl: widget.user.photoProfil,
            onPhotoUpdated: () {
              // Recharger les informations de l'utilisateur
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
          _buildProfilMenuItem(
            Icons.manage_accounts_rounded,
            'Utilisateurs',
            () => setState(() => _currentIndex = 1),
          ),
          _buildProfilMenuItem(
            Icons.medical_services_rounded,
            'Médecins',
            () => _navigate(const MedecinListPage()),
          ),
          _buildProfilMenuItem(
            Icons.bar_chart_rounded,
            'Rapports globaux',
            () => _navigate(
              const RapportsPage(
                patientId: '00000000-0000-0000-0000-000000000000',
              ),
            ),
          ),
          _buildProfilMenuItem(
            Icons.list_alt_rounded,
            'Logs & Audit',
            () => _navigate(const LogsEtAuditPage()),
          ),
          _buildProfilMenuItem(
            Icons.security_rounded,
            'Sécurité',
            () => _navigate(const ConfigSecuritePage()),
          ),
          _buildProfilMenuItem(
            Icons.notifications_active_rounded,
            'Notifications',
            () => _navigate(const ConfigNotificationsPage()),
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
  }

  // ==========================================================================
  // HELPERS / WIDGETS COMMUNS
  // ==========================================================================

  Widget _buildSectionTitle(String title) =>
      Text(title, style: Theme.of(context).textTheme.titleLarge);

  Widget _buildNavCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? badge,
    bool isLoading = false,
    required VoidCallback onTap,
  }) {
    return Container(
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
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: isLoading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : badge != null
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  badge,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              )
            : const Icon(Icons.chevron_right, color: AppColors.textTertiary),
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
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

  Widget _buildProfilMenuItem(IconData icon, String label, VoidCallback onTap) {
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

  // ── Utilitaires privés ────────────────────────────────────────────────────

  String _formatHeure(DateTime dt) {
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  Color? _hexToColor(String hex) {
    try {
      final h = hex.replaceAll('#', '');
      return Color(int.parse('FF$h', radix: 16));
    } catch (_) {
      return null;
    }
  }

  (IconData, Color) _iconPourSeverite(String severite, String categorie) {
    if (severite == 'danger') return (Icons.warning_rounded, AppColors.danger);
    if (severite == 'warning') {
      return (Icons.info_outline_rounded, AppColors.warning);
    }
    return switch (categorie) {
      'auth' => (Icons.login_rounded, AppColors.success),
      'securite' => (Icons.lock_rounded, AppColors.danger),
      'utilisateur' => (Icons.person_rounded, AppColors.primary),
      'medical' => (Icons.favorite_rounded, AppColors.ai),
      _ => (Icons.circle_outlined, AppColors.textSecondary),
    };
  }
}

// =============================================================================
// DATA CLASSES INTERNES
// =============================================================================

class _StatCard {
  final String label;
  final String value;
  final String sousTitre;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.sousTitre,
    required this.icon,
    required this.color,
  });
}

class _QuickItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickItem(this.icon, this.label, this.color, this.onTap);
}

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
              textAlign: TextAlign.center,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
