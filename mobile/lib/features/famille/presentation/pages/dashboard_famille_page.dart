// mobile_flutter/lib/features/famille/presentation/pages/dashboard_famille_page.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../notifications/presentation/pages/configuration_page.dart';
import '../../data/models/famille_dashboard_models.dart';
import '../bloc/famille_bloc.dart';
import '../bloc/famille_event.dart';
import '../widgets/patient_suivi_card.dart';
import '../widgets/alerte_famille_card.dart';
import '../widgets/constante_famille_card.dart';
import '../widgets/detail_proche_page.dart';
import 'historique_alertes_page.dart';
import 'parametres_famille_page.dart';
// ── NOUVEL IMPORT POUR LA MESSAGERIE ───────────────────────────────────────
import '../../../messaging/presentation/pages/conversation_list_page.dart';
// ── NOUVEL IMPORT POUR LE PHOTO PROFILE PICKER ────────────────────────────
import '../../../auth/presentation/widgets/photo_profil_picker.dart';
import '../../../../injection_container.dart';

class DashboardFamillePage extends StatefulWidget {
  final UserModel user;

  // ── CORRECTIF : Suppression du paramètre token ────────────────────────────
  const DashboardFamillePage({super.key, required this.user});

  @override
  State<DashboardFamillePage> createState() => _DashboardFamillePageState();
}

class _DashboardFamillePageState extends State<DashboardFamillePage> {
  int _currentIndex = 0;

  static const Color _famillePrimary = AppColors.primary;
  static const Color _familleLight = AppColors.primaryContainer;
  static const Color _familleDark = AppColors.primaryDark;

  void _navigate(Widget page) {
    final familleBloc = context.read<FamilleBloc>();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(value: familleBloc, child: page),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      // ── CORRECTIF : Plus de token dans l'événement ──────────────────────
      create: (_) => sl<FamilleBloc>()..add(const FamilleDashboardLoaded()),
      child: BlocListener<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is AuthLoggedOut) {}
        },
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: _buildAppBar(),
          body: IndexedStack(
            index: _currentIndex,
            children: [
              _buildAccueilTab(),
              _buildProchesTab(),
              _buildAlertesTab(),
              _buildProfilTab(),
            ],
          ),
          bottomNavigationBar: _buildBottomNav(),
        ),
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────────────────

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: _famillePrimary,
      foregroundColor: Colors.white,
      elevation: 0,
      leading: Padding(
        padding: const EdgeInsets.all(10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.asset(
            'assets/images/logo.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.favorite_rounded,
                color: Colors.white,
                size: 20,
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
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const Text(
            'Suivi de mes proches',
            style: TextStyle(fontSize: 12, color: Colors.white70),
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
        // Badge alertes non vues
        BlocBuilder<FamilleBloc, FamilleState>(
          builder: (context, state) {
            final nb = state is FamilleDashboardSuccess
                ? state.nbAlertesNonVues
                : 0;
            return Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_outlined),
                  onPressed: () {
                    setState(() => _currentIndex = 2);
                  },
                ),
                if (nb > 0)
                  Positioned(
                    right: 8,
                    top: 8,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$nb',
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
        BlocBuilder<FamilleBloc, FamilleState>(
          builder: (context, state) => IconButton(
            icon: state is FamilleLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<FamilleBloc>().add(
              const FamilleDashboardRefreshed(),
            ),
          ),
        ),
      ],
    );
  }

  // ── Bottom Navigation ─────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    return BlocBuilder<FamilleBloc, FamilleState>(
      builder: (context, state) {
        final nbAlertes = state is FamilleDashboardSuccess
            ? state.nbAlertesNonVues
            : 0;
        return NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (i) => setState(() => _currentIndex = i),
          backgroundColor: Colors.white,
          indicatorColor: _familleLight,
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded, color: _famillePrimary),
              label: 'Accueil',
            ),
            const NavigationDestination(
              icon: Icon(Icons.people_outline),
              selectedIcon: Icon(Icons.people_rounded, color: _famillePrimary),
              label: 'Mes proches',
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
                color: _famillePrimary,
              ),
              label: 'Alertes',
            ),
            const NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person_rounded, color: _famillePrimary),
              label: 'Profil',
            ),
          ],
        );
      },
    );
  }

  // ── Onglet Accueil ────────────────────────────────────────────────────────

  Widget _buildAccueilTab() {
    return BlocBuilder<FamilleBloc, FamilleState>(
      builder: (context, state) {
        if (state is FamilleLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is FamilleError) {
          return _buildErreur(context, state.message);
        }
        if (state is FamilleDashboardSuccess) {
          return _buildAccueilContent(context, state);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildAccueilContent(
    BuildContext context,
    FamilleDashboardSuccess state,
  ) {
    return RefreshIndicator(
      color: _famillePrimary,
      onRefresh: () async =>
          context.read<FamilleBloc>().add(const FamilleDashboardRefreshed()),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bannière urgences si nécessaire
            if (state.nbUrgences > 0) _buildBanniereUrgence(state.nbUrgences),

            // Carte résumé global
            _buildCarteResume(state),
            const SizedBox(height: 20),

            // Aperçu des proches
            _buildSectionTitle(
              'Mes proches',
              Icons.people_rounded,
              action: TextButton(
                onPressed: () => setState(() => _currentIndex = 1),
                child: const Text('Voir tous'),
              ),
            ),
            const SizedBox(height: 12),

            if (state.proches.isEmpty)
              _buildAucunProche()
            else
              ...state.proches
                  .take(3)
                  .map(
                    (p) => PatientSuiviCard(
                      patient: p,
                      onTap: () => _navigate(
                        DetailProchePage(
                          patientId: p.id,
                          nomPatient: p.nomComplet,
                        ),
                      ),
                      onVoirConstantes: () => _navigate(
                        DetailProchePage(
                          patientId: p.id,
                          nomPatient: p.nomComplet,
                        ),
                      ),
                    ),
                  ),

            const SizedBox(height: 20),

            // Alertes récentes
            _buildSectionTitle(
              'Alertes récentes',
              Icons.warning_amber_rounded,
              action: TextButton(
                onPressed: () => setState(() => _currentIndex = 2),
                child: const Text('Voir toutes'),
              ),
            ),
            const SizedBox(height: 12),

            if (state.alertes.isEmpty)
              _buildAucuneAlerte()
            else
              ...state.alertes
                  .take(3)
                  .map(
                    (a) => AlerteFamilleCard(
                      alerte: a,
                      onTap: () {
                        if (!a.vue) {
                          context.read<FamilleBloc>().add(
                            FamilleAlerteMarqueeVue(alerteId: a.id),
                          );
                        }
                      },
                    ),
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildBanniereUrgence(int nb) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.red.shade300, width: 1.5),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: Colors.red,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.emergency_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$nb proche(s) en urgence !',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const Text(
                  'Contactez le médecin ou les services d\'urgence',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => setState(() => _currentIndex = 1),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Voir'),
          ),
        ],
      ),
    );
  }

  Widget _buildCarteResume(FamilleDashboardSuccess state) {
    final nbNormal = state.proches
        .where((p) => p.statutSante == 'normal')
        .length;
    final nbWarning = state.proches.where((p) => p.estEnWarning).length;
    final nbUrgence = state.proches.where((p) => p.estEnUrgence).length;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_famillePrimary, _familleDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _famillePrimary.withValues(alpha: 0.35),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Mes proches',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${state.proches.length} personne(s) suivie(s)',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.favorite_rounded,
                color: Colors.white30,
                size: 60,
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Statuts
          Row(
            children: [
              _statBadge('$nbNormal Normal', Colors.green),
              const SizedBox(width: 8),
              if (nbWarning > 0)
                _statBadge('$nbWarning Attention', Colors.orange),
              const SizedBox(width: 8),
              if (nbUrgence > 0) _statBadge('$nbUrgence Urgence', Colors.red),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBadge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildAucunProche() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _familleLight),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_outline,
            size: 48,
            color: _famillePrimary.withValues(alpha: 0.4),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucun proche lié pour l\'instant',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          const Text(
            'Demandez à votre proche de vous envoyer une invitation depuis son compte patient.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildAucuneAlerte() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: Colors.green,
            size: 28,
          ),
          SizedBox(width: 12),
          Text(
            'Aucune alerte récente — tout va bien !',
            style: TextStyle(color: Colors.green, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  // ── Onglet Mes Proches ────────────────────────────────────────────────────

  Widget _buildProchesTab() {
    return BlocBuilder<FamilleBloc, FamilleState>(
      builder: (context, state) {
        if (state is FamilleLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is FamilleError) {
          return _buildErreur(context, state.message);
        }
        if (state is FamilleDashboardSuccess) {
          return _buildProchesContent(context, state);
        }
        if (state is FamilleDetailLoading) {
          return _buildProchesContent(
            context,
            state.previous,
            chargement: true,
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildProchesContent(
    BuildContext context,
    FamilleDashboardSuccess state, {
    bool chargement = false,
  }) {
    if (state.proches.isEmpty) {
      return Center(child: _buildAucunProche());
    }

    return Column(
      children: [
        if (chargement) const LinearProgressIndicator(color: _famillePrimary),

        // En-tête avec compteur
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          color: _famillePrimary.withValues(alpha: 0.06),
          child: Row(
            children: [
              const Icon(
                Icons.people_rounded,
                color: _famillePrimary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                '${state.proches.length} proche(s) suivi(s)',
                style: const TextStyle(
                  color: _famillePrimary,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            color: _famillePrimary,
            onRefresh: () async => context.read<FamilleBloc>().add(
              const FamilleDashboardRefreshed(),
            ),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: state.proches.length,
              itemBuilder: (context, i) {
                final proche = state.proches[i];
                return _buildCarteProche(context, proche);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCarteProche(BuildContext context, PatientSuiviModel proche) {
    final couleur = proche.estEnUrgence
        ? Colors.red
        : proche.estEnWarning
        ? Colors.orange
        : Colors.green;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: couleur.withValues(alpha: 0.3), width: 1.5),
      ),
      color: Colors.white,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _navigate(
          DetailProchePage(patientId: proche.id, nomPatient: proche.nomComplet),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête de la carte
              Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: couleur.withValues(alpha: 0.15),
                    child: Text(
                      proche.initiales,
                      style: TextStyle(
                        color: couleur,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          proche.nomComplet,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.family_restroom_rounded,
                              size: 13,
                              color: Colors.grey[500],
                            ),
                            const SizedBox(width: 4),
                            Text(
                              proche.lienLabel,
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  // Statut badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: couleur.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: couleur.withValues(alpha: 0.4)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          proche.estEnUrgence
                              ? Icons.emergency_rounded
                              : proche.estEnWarning
                              ? Icons.warning_amber_rounded
                              : Icons.check_circle_rounded,
                          color: couleur,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          proche.estEnUrgence
                              ? 'URGENCE'
                              : proche.estEnWarning
                              ? 'ATTENTION'
                              : 'NORMAL',
                          style: TextStyle(
                            color: couleur,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Score santé
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Score santé',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: proche.scoreSante / 100,
                            backgroundColor: Colors.grey.withValues(
                              alpha: 0.15,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(couleur),
                            minHeight: 8,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${proche.scoreSante.toStringAsFixed(0)}/100',
                          style: TextStyle(
                            color: couleur,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  if (proche.nbAlertesActives > 0)
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '${proche.nbAlertesActives}',
                        style: const TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                ],
              ),

              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Dernières constantes
              if (proche.dernieresConstantes.isNotEmpty) ...[
                Text(
                  'Dernières constantes',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: proche.dernieresConstantes.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, i) => ConstanteFamilleCard(
                      constante: proche.dernieresConstantes[i],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _navigate(
                        DetailProchePage(
                          patientId: proche.id,
                          nomPatient: proche.nomComplet,
                        ),
                      ),
                      icon: const Icon(Icons.visibility_rounded, size: 16),
                      label: const Text('Voir détail'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _famillePrimary,
                        side: BorderSide(
                          color: _famillePrimary.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (proche.nomMedecin != null)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _showContactMedecin(proche),
                        icon: const Icon(
                          Icons.local_hospital_rounded,
                          size: 16,
                        ),
                        label: const Text('Médecin'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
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

              // Info dernière mesure
              if (proche.derniereMesureA != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 12,
                      color: Colors.grey[400],
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Dernière mesure: ${_formatDate(proche.derniereMesureA!)}',
                      style: TextStyle(color: Colors.grey[500], fontSize: 11),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  // ── Onglet Alertes ────────────────────────────────────────────────────────

  Widget _buildAlertesTab() {
    return BlocBuilder<FamilleBloc, FamilleState>(
      builder: (context, state) {
        if (state is FamilleLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is FamilleError) {
          return _buildErreur(context, state.message);
        }
        if (state is FamilleDashboardSuccess) {
          return _buildAlertesContent(context, state);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildAlertesContent(
    BuildContext context,
    FamilleDashboardSuccess state,
  ) {
    final urgentes = state.alertes.where((a) => a.type == 'urgent').toList();
    final autres = state.alertes.where((a) => a.type != 'urgent').toList();

    return Column(
      children: [
        // En-tête avec compteurs
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              _alerteCompteur('${urgentes.length}', 'Urgences', Colors.red),
              const SizedBox(width: 12),
              _alerteCompteur(
                '${state.nbAlertesNonVues}',
                'Non vues',
                _famillePrimary,
              ),
              const SizedBox(width: 12),
              _alerteCompteur('${state.alertes.length}', 'Total', Colors.grey),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.history_rounded, size: 16),
                label: const Text('Historique'),
                onPressed: () => _navigate(const HistoriqueAlertesPage()),
                style: TextButton.styleFrom(foregroundColor: _famillePrimary),
              ),
            ],
          ),
        ),

        Expanded(
          child: RefreshIndicator(
            color: _famillePrimary,
            onRefresh: () async => context.read<FamilleBloc>().add(
              const FamilleDashboardRefreshed(),
            ),
            child: state.alertes.isEmpty
                ? Center(child: _buildAucuneAlerte())
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      // Urgences en premier
                      if (urgentes.isNotEmpty) ...[
                        _alerteSectionTitle('🚨 Urgences', Colors.red),
                        const SizedBox(height: 8),
                        ...urgentes.map(
                          (a) => AlerteFamilleCard(
                            alerte: a,
                            onTap: () => _marquerVue(context, a),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      // Autres alertes
                      if (autres.isNotEmpty) ...[
                        _alerteSectionTitle('⚠️ Autres alertes', Colors.orange),
                        const SizedBox(height: 8),
                        ...autres.map(
                          (a) => AlerteFamilleCard(
                            alerte: a,
                            onTap: () => _marquerVue(context, a),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _alerteCompteur(String valeur, String label, Color couleur) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          valeur,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: couleur,
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
      ],
    );
  }

  Widget _alerteSectionTitle(String titre, Color couleur) {
    return Text(
      titre,
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: couleur,
      ),
    );
  }

  void _marquerVue(BuildContext context, AlerteFamilleModel alerte) {
    if (!alerte.vue) {
      context.read<FamilleBloc>().add(
        FamilleAlerteMarqueeVue(alerteId: alerte.id),
      );
    }
  }

  // ── Onglet Profil (MODIFIÉ AVEC PHOTO PROFILE PICKER ET MESSAGERIE) ──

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
          const SizedBox(height: 16),

          Text(
            widget.user.nomComplet,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
            decoration: BoxDecoration(
              color: _familleLight,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.favorite_rounded, color: _famillePrimary, size: 15),
                SizedBox(width: 5),
                Text(
                  'Membre famille',
                  style: TextStyle(
                    color: _famillePrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.user.email,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 32),

          // ✅ SECTION SUIVI AVEC MESSAGERIE
          _buildProfilSection('Suivi', [
            // ✅ NOUVEAU : Messages
            (
              Icons.message_outlined,
              'Mes messages',
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ConversationListPage()),
              ),
            ),
            (
              Icons.people_rounded,
              'Mes proches',
              () => setState(() => _currentIndex = 1),
            ),
            (
              Icons.notifications_outlined,
              'Mes alertes',
              () => setState(() => _currentIndex = 2),
            ),
            (
              Icons.history_rounded,
              'Historique des alertes',
              () => _navigate(const HistoriqueAlertesPage()),
            ),
          ]),
          const SizedBox(height: 16),
          _buildProfilSection('Compte', [
            (
              Icons.notifications_active_outlined,
              'Notifications',
              () => _navigate(const ConfigurationNotificationPage()),
            ),
            (
              Icons.settings_outlined,
              'Paramètres famille',
              () => _navigate(ParametresFamillePage(user: widget.user)),
            ),
          ]),
          const SizedBox(height: 24),

          ElevatedButton.icon(
            onPressed: _showLogoutDialog,
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Se déconnecter'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red[600],
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfilSection(
    String titre,
    List<(IconData, String, VoidCallback)> items,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          titre,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
          ),
          child: Column(
            children: items.asMap().entries.map((e) {
              return Column(
                children: [
                  ListTile(
                    leading: Icon(e.value.$1, color: _famillePrimary, size: 22),
                    title: Text(
                      e.value.$2,
                      style: const TextStyle(fontSize: 14),
                    ),
                    trailing: const Icon(
                      Icons.chevron_right,
                      color: Colors.grey,
                    ),
                    onTap: e.value.$3,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  if (e.key < items.length - 1)
                    Divider(
                      height: 1,
                      color: Colors.grey.withValues(alpha: 0.15),
                    ),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  Widget _buildSectionTitle(String titre, IconData icon, {Widget? action}) {
    return Row(
      children: [
        Icon(icon, color: _famillePrimary, size: 20),
        const SizedBox(width: 8),
        Text(
          titre,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        if (action != null) ...[const Spacer(), action],
      ],
    );
  }

  Widget _buildErreur(BuildContext context, String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.wifi_off_rounded,
              size: 64,
              color: _famillePrimary.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            const Text(
              'Impossible de charger les données',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () => context.read<FamilleBloc>().add(
                const FamilleDashboardLoaded(),
              ),
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _famillePrimary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes}min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    return 'Il y a ${diff.inDays}j';
  }

  void _showContactMedecin(PatientSuiviModel proche) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.local_hospital_rounded, color: Colors.teal),
                SizedBox(width: 8),
                Text(
                  'Médecin de',
                  style: TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              proche.nomComplet,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            if (proche.nomMedecin != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Colors.teal,
                  child: Icon(Icons.person_rounded, color: Colors.white),
                ),
                title: Text(
                  proche.nomMedecin!,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: proche.telephoneMedecin != null
                    ? Text(proche.telephoneMedecin!)
                    : null,
              ),
            const SizedBox(height: 8),
            if (proche.telephoneMedecin != null)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.phone_rounded),
                  label: Text('Appeler ${proche.telephoneMedecin}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
          ],
        ),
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
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[600]),
            child: const Text(
              'Se déconnecter',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
