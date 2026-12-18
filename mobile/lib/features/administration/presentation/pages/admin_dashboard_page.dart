import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../auth/data/models/user_model.dart';
import 'logs_et_audit_page.dart';
import 'config_securite_page.dart';
import 'config_notifications_page.dart';
import 'administration_page.dart';
import '../../../users/medecin/presentation/pages/medecin_list_page.dart';
import '../../../users/medecin/presentation/pages/utilisateur_list_page.dart';
import '../../../users/patient/presentation/pages/patient_list_page.dart';
import '../../../alertes_intelligentes/presentation/pages/alerte_list_page.dart';
import '../../../rapports/presentation/pages/rapports_page.dart';
import '../../../notifications/presentation/pages/historique_page.dart';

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

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state is AuthLoggedOut) {
          // Géré dans main.dart
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: _buildAppBar(),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildDashboardTab(),
            _buildUtilisateursTab(),
            _buildSystemeTab(),
            _buildProfilTab(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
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

  void _navigate(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  // ── Onglet Dashboard ───────────────────────────────────────────────────────

  Widget _buildDashboardTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildWelcomeBanner(),
          const SizedBox(height: 20),
          _buildSectionTitle('Vue d\'ensemble'),
          const SizedBox(height: 12),
          _buildStatsGrid(),
          const SizedBox(height: 20),
          _buildSectionTitle('Accès rapides'),
          const SizedBox(height: 12),
          _buildQuickAccess(),
          const SizedBox(height: 20),
          _buildSectionTitle('Activité récente'),
          const SizedBox(height: 12),
          _buildRecentActivity(),
        ],
      ),
    );
  }

  Widget _buildWelcomeBanner() {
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
                const Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '86',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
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
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        color: Colors.white,
                        size: 14,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Très bon état',
                        style: TextStyle(color: Colors.white, fontSize: 12),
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

  Widget _buildStatsGrid() {
    final stats = [
      StatData('Utilisateurs', '124', Icons.people_rounded, AppColors.primary),
      StatData(
        'Patients',
        '87',
        Icons.personal_injury_rounded,
        AppColors.success,
      ),
      StatData('Médecins', '18', Icons.medical_services_rounded, AppColors.ai),
      StatData(
        'Alertes actives',
        '5',
        Icons.warning_rounded,
        AppColors.warning,
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      children: stats.map((s) => _buildStatCard(s)).toList(),
    );
  }

  Widget _buildStatCard(StatData data) {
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
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    data.value,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    data.label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuickAccess() {
    final items = [
      QuickItem(
        icon: Icons.person_add_rounded,
        label: 'Créer utilisateur',
        color: AppColors.primary,
        onTap: () => _navigate(const UtilisateurListPage(role: '')),
      ),
      QuickItem(
        icon: Icons.list_alt_rounded,
        label: 'Logs & Audit',
        color: AppColors.warning,
        onTap: () => _navigate(const LogsEtAuditPage()),
      ),
      QuickItem(
        icon: Icons.security_rounded,
        label: 'Sécurité',
        color: AppColors.danger,
        onTap: () => _navigate(const ConfigSecuritePage()),
      ),
      QuickItem(
        icon: Icons.notifications_active_rounded,
        label: 'Notifications',
        color: AppColors.ai,
        onTap: () => _navigate(const ConfigNotificationsPage()),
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

  Widget _buildRecentActivity() {
    final activities = [
      ActivityItem(
        Icons.login_rounded,
        'Connexion Dr. Martin',
        '2 min',
        AppColors.success,
      ),
      ActivityItem(
        Icons.warning_rounded,
        'Alerte urgente — Patient #42',
        '15 min',
        AppColors.danger,
      ),
      ActivityItem(
        Icons.person_add_rounded,
        'Nouveau patient enregistré',
        '1h',
        AppColors.primary,
      ),
      ActivityItem(
        Icons.lock_rounded,
        'Tentative de connexion échouée',
        '2h',
        AppColors.warning,
      ),
    ];

    return Column(
      children: activities.map((a) => _buildActivityRow(a)).toList(),
    );
  }

  Widget _buildActivityRow(ActivityItem a) {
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
              color: a.color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(a.icon, color: a.color, size: 16),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              a.label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            a.time,
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  // ── Onglet Utilisateurs ───────────────────────────────────────────────────

  Widget _buildUtilisateursTab() {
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
          badge: '124',
          onTap: () => _navigate(const UtilisateurListPage(role: '')),
        ),
        const SizedBox(height: 10),
        _buildNavCard(
          icon: Icons.medical_services_rounded,
          color: AppColors.ai,
          title: 'Médecins',
          subtitle: 'Gérer les comptes et affectations médecins',
          badge: '18',
          onTap: () => _navigate(const MedecinListPage()),
        ),
        const SizedBox(height: 10),
        _buildNavCard(
          icon: Icons.personal_injury_rounded,
          color: AppColors.primary,
          title: 'Patients',
          subtitle: 'Vue globale de tous les patients enregistrés',
          badge: '87',
          onTap: () => _navigate(const PatientListPage()),
        ),
        const SizedBox(height: 10),
        _buildNavCard(
          icon: Icons.family_restroom_rounded,
          color: AppColors.warning,
          title: 'Membres famille',
          subtitle: 'Comptes proches et liens patients',
          onTap: () => _navigate(const UtilisateurListPage(role: 'famille')),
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
  }

  // ── Onglet Système ────────────────────────────────────────────────────────

  Widget _buildSystemeTab() {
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
          onTap: () => _navigate(const AlerteListPage()),
        ),
        const SizedBox(height: 10),
        _buildNavCard(
          icon: Icons.bar_chart_rounded,
          color: AppColors.primary,
          title: 'Rapports globaux',
          subtitle: 'Statistiques et exports pour l\'ensemble de la plateforme',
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
  }

  // ── Onglet Profil Admin ───────────────────────────────────────────────────

  Widget _buildProfilTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          CircleAvatar(
            radius: 48,
            backgroundColor: AppColors.primaryContainer,
            child: Text(
              '${widget.user.prenom[0]}${widget.user.nom[0]}'.toUpperCase(),
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 32,
              ),
            ),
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
            icon: Icons.manage_accounts_rounded,
            label: 'Utilisateurs',
            onTap: () => setState(() => _currentIndex = 1),
          ),
          _buildProfilMenuItem(
            icon: Icons.medical_services_rounded,
            label: 'Médecins',
            onTap: () => _navigate(const MedecinListPage()),
          ),
          _buildProfilMenuItem(
            icon: Icons.bar_chart_rounded,
            label: 'Rapports globaux',
            onTap: () => _navigate(
              const RapportsPage(
                patientId: '00000000-0000-0000-0000-000000000000',
              ),
            ),
          ),
          _buildProfilMenuItem(
            icon: Icons.list_alt_rounded,
            label: 'Logs & Audit',
            onTap: () => _navigate(const LogsEtAuditPage()),
          ),
          _buildProfilMenuItem(
            icon: Icons.security_rounded,
            label: 'Sécurité',
            onTap: () => _navigate(const ConfigSecuritePage()),
          ),
          _buildProfilMenuItem(
            icon: Icons.notifications_active_rounded,
            label: 'Notifications',
            onTap: () => _navigate(const ConfigNotificationsPage()),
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

  Widget _buildProfilMenuItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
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

  // ── Widgets utilitaires ───────────────────────────────────────────────────

  Widget _buildSectionTitle(String title) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }

  Widget _buildNavCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    String? badge,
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
        trailing: badge != null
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
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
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
}

// ── Modèles internes ──────────────────────────────────────────────────────────

class StatData {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  StatData(this.label, this.value, this.icon, this.color);
}

class QuickItem {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  QuickItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}

class ActivityItem {
  final IconData icon;
  final String label;
  final String time;
  final Color color;

  ActivityItem(this.icon, this.label, this.time, this.color);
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
