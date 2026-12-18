// lib/features/patient/presentation/pages/patient_dashboard_page.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS :
//   FIX-UI-01 : Gestion propre des états Loading / Loaded / Error avec retry
//   FIX-UI-02 : Médecin traitant affiché si présent, vide sinon
//   FIX-UI-03 : Données mock du profil patient (groupe sanguin, score santé)
//   FIX-UI-04 : Pull-to-refresh fonctionnel
//   FIX-UI-05 : Pas de chargement infini — timeout + bouton réessayer
// ════════════════════════════════════════════════════════════════════════════

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/patient_dashboard_model.dart';
import '../../data/models/vital_sign_model.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import 'add_vital_sign_page.dart';
import 'patient_history_page.dart';
import 'patient_alerts_page.dart';
import 'edit_patient_profile_page.dart';
import 'patient_settings_page.dart';
import 'patient_recherche_medecin_page.dart';

// ─────────────────────────────────────────────────────────────────────────────
// Constantes visuelles locales
// ─────────────────────────────────────────────────────────────────────────────

const _kCardRadius = 16.0;
const _kPrimary = AppColors.primary;
const _kSuccess = AppColors.success;
const _kWarning = AppColors.warning;
const _kDanger = AppColors.danger;
const _kBg = AppColors.background;
const _kBorder = AppColors.border;
const _kTextPrimary = AppColors.textPrimary;
const _kTextSecondary = AppColors.textSecondary;

// ─────────────────────────────────────────────────────────────────────────────
// PAGE PRINCIPALE
// ─────────────────────────────────────────────────────────────────────────────

class PatientDashboardPage extends StatelessWidget {
  const PatientDashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: AppBar(
        title: const Text('Mon Tableau de bord'),
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Paramètres',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PatientSettingsPage()),
            ),
          ),
        ],
      ),
      body: BlocConsumer<PatientBloc, PatientState>(
        listener: (context, state) {
          if (state is PatientError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: _kDanger,
                behavior: SnackBarBehavior.floating,
                action: SnackBarAction(
                  label: 'Réessayer',
                  textColor: Colors.white,
                  onPressed: () =>
                      context.read<PatientBloc>().add(const FetchDashboard()),
                ),
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is PatientLoading) {
            return const _LoadingView();
          }
          if (state is PatientDashboardLoaded) {
            return _DashboardView(dashboard: state.dashboardData);
          }
          if (state is PatientError) {
            return _ErrorView(
              message: state.message,
              onRetry: () =>
                  context.read<PatientBloc>().add(const FetchDashboard()),
            );
          }
          // État initial — ne devrait pas rester ici
          return const _LoadingView();
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: _kPrimary,
        foregroundColor: Colors.white,
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const AddVitalSignPage()),
        ),
        icon: const Icon(Icons.add),
        label: const Text('Mesure'),
        tooltip: 'Ajouter une mesure vitale',
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VUE CHARGEMENT
// ─────────────────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: _kPrimary),
          SizedBox(height: 16),
          Text(
            'Chargement du tableau de bord…',
            style: TextStyle(color: _kTextSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VUE ERREUR
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _kDanger.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: _kDanger,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Impossible de charger le tableau de bord',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: _kTextPrimary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(fontSize: 13, color: _kTextSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _kPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// VUE DASHBOARD CHARGÉE
// ─────────────────────────────────────────────────────────────────────────────

class _DashboardView extends StatelessWidget {
  final PatientDashboardModel dashboard;

  const _DashboardView({required this.dashboard});

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      color: _kPrimary,
      onRefresh: () async {
        context.read<PatientBloc>().add(const RefreshDashboard());
        // Attendre un court délai pour que le bloc traite l'event
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── En-tête patient ──────────────────────────────────────────
            _PatientHeader(dashboard: dashboard),
            const SizedBox(height: 16),

            // ── Score de santé ───────────────────────────────────────────
            _ScoreSanteCard(dashboard: dashboard),
            const SizedBox(height: 16),

            // ── Médecin traitant ─────────────────────────────────────────
            _MedecinTraitantCard(medecinTraitant: dashboard.medecinTraitant),
            const SizedBox(height: 16),

            // ── Alertes actives ──────────────────────────────────────────
            if (dashboard.alertesActives.isNotEmpty) ...[
              _AlertesBanner(
                nbAlertes: dashboard.nbAlertesTotal,
                nbCritiques: dashboard.nbAlertesCritiques,
              ),
              const SizedBox(height: 16),
            ],

            // ── Dernières constantes ─────────────────────────────────────
            _SectionTitle(
              title: 'Dernières constantes',
              actionLabel: 'Voir tout',
              onAction: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PatientHistoryPage()),
              ),
            ),
            const SizedBox(height: 10),
            if (dashboard.dernieresMesures.isEmpty)
              _EmptyMesures(
                onAjouter: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AddVitalSignPage()),
                ),
              )
            else
              ...dashboard.dernieresMesures.values.map(
                (v) => _VitalCard(vital: v),
              ),

            const SizedBox(height: 16),

            // ── Actions rapides ──────────────────────────────────────────
            const _SectionTitle(title: 'Actions rapides'),
            const SizedBox(height: 10),
            _ActionsRapides(dashboard: dashboard),

            const SizedBox(height: 80), // espace FAB
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// EN-TÊTE PATIENT
// ─────────────────────────────────────────────────────────────────────────────

class _PatientHeader extends StatelessWidget {
  final PatientDashboardModel dashboard;

  const _PatientHeader({required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final heure = DateTime.now().hour;
    final salutation = heure < 12
        ? 'Bonjour'
        : heure < 18
        ? 'Bon après-midi'
        : 'Bonsoir';

    final nomAffiche = dashboard.patientNom.isNotEmpty
        ? dashboard.patientNom
        : 'Patient';

    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: _kPrimary.withValues(alpha: 0.12),
          child: Text(
            nomAffiche.isNotEmpty ? nomAffiche[0].toUpperCase() : 'P',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: _kPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$salutation,',
                style: const TextStyle(fontSize: 13, color: _kTextSecondary),
              ),
              Text(
                nomAffiche,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _kTextPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (dashboard.notificationsNonLues > 0)
          Stack(
            children: [
              IconButton(
                icon: const Icon(
                  Icons.notifications_active_rounded,
                  color: _kPrimary,
                ),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PatientAlertsPage()),
                ),
              ),
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: _kDanger,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${dashboard.notificationsNonLues}',
                    style: const TextStyle(
                      fontSize: 9,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// SCORE DE SANTÉ
// ─────────────────────────────────────────────────────────────────────────────

class _ScoreSanteCard extends StatelessWidget {
  final PatientDashboardModel dashboard;

  const _ScoreSanteCard({required this.dashboard});

  Color get _scoreColor {
    try {
      final hex = dashboard.scoreCouleur.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return _kSuccess;
    }
  }

  @override
  Widget build(BuildContext context) {
    final score = dashboard.scoreSante;
    final interpretation = dashboard.scoreInterpretation;
    final color = _scoreColor;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [_kPrimary, _kPrimary.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(_kCardRadius),
        boxShadow: [
          BoxShadow(
            color: _kPrimary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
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
                  'Score de santé',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  score > 0 ? '$score / 100' : '– / 100',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    score > 0 ? interpretation : 'Aucune mesure',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          // Cercle de score
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: score / 100,
                  strokeWidth: 6,
                  backgroundColor: Colors.white.withValues(alpha: 0.3),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    score > 0 ? color : Colors.white54,
                  ),
                ),
                Center(
                  child: Icon(
                    score >= 70
                        ? Icons.favorite_rounded
                        : score >= 40
                        ? Icons.favorite_border_rounded
                        : Icons.heart_broken_rounded,
                    color: Colors.white,
                    size: 28,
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

// ─────────────────────────────────────────────────────────────────────────────
// MÉDECIN TRAITANT — FIX-UI-02
// ─────────────────────────────────────────────────────────────────────────────

class _MedecinTraitantCard extends StatelessWidget {
  final MedecinTraitantInfo? medecinTraitant;

  const _MedecinTraitantCard({required this.medecinTraitant});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kCardRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: medecinTraitant != null
                  ? _kPrimary.withValues(alpha: 0.1)
                  : const Color(0xFF9CA3AF).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medical_services_rounded,
              color: medecinTraitant != null
                  ? _kPrimary
                  : const Color(0xFF9CA3AF),
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Médecin traitant',
                  style: TextStyle(
                    fontSize: 12,
                    color: _kTextSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                if (medecinTraitant != null) ...[
                  Text(
                    medecinTraitant!.nomComplet,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: _kTextPrimary,
                    ),
                  ),
                  if (medecinTraitant!.specialite != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      medecinTraitant!.specialite!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: _kTextSecondary,
                      ),
                    ),
                  ],
                  if (medecinTraitant!.source == 'externe')
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: _kWarning.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Text(
                        'Hors application',
                        style: TextStyle(
                          fontSize: 10,
                          color: _kWarning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ] else ...[
                  const Text(
                    'Aucun médecin affecté',
                    style: TextStyle(
                      fontSize: 14,
                      color: _kTextSecondary,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Bouton chercher si pas de médecin
          if (medecinTraitant == null)
            TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const PatientRechercheMedecinPage(),
                ),
              ),
              child: const Text(
                'Chercher',
                style: TextStyle(color: _kPrimary, fontWeight: FontWeight.w600),
              ),
            ),
          if (medecinTraitant != null &&
              medecinTraitant!.estDansLeSysteme &&
              medecinTraitant!.telephone != null)
            IconButton(
              icon: const Icon(Icons.phone_rounded, color: _kPrimary, size: 20),
              tooltip: 'Appeler',
              onPressed: () {
                // Intégration tel: URL scheme
              },
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BANNIÈRE ALERTES
// ─────────────────────────────────────────────────────────────────────────────

class _AlertesBanner extends StatelessWidget {
  final int nbAlertes;
  final int nbCritiques;

  const _AlertesBanner({required this.nbAlertes, required this.nbCritiques});

  @override
  Widget build(BuildContext context) {
    final color = nbCritiques > 0 ? _kDanger : _kWarning;
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PatientAlertsPage()),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(_kCardRadius),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Icon(
              nbCritiques > 0
                  ? Icons.warning_amber_rounded
                  : Icons.notifications_active_rounded,
              color: color,
              size: 22,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                nbCritiques > 0
                    ? '$nbAlertes alerte(s) dont $nbCritiques critique(s)'
                    : '$nbAlertes alerte(s) active(s)',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// CARTE VITALE
// ─────────────────────────────────────────────────────────────────────────────

class _VitalCard extends StatelessWidget {
  final VitalSignModel vital;

  const _VitalCard({required this.vital});

  Color get _niveauColor {
    switch (vital.niveauAlerte) {
      case 'urgent':
      case 'critique':
        return _kDanger;
      case 'warning':
      case 'attention':
        return _kWarning;
      default:
        return _kSuccess;
    }
  }

  IconData get _typeIcon {
    switch (vital.type) {
      case 'frequence_cardiaque':
        return Icons.favorite_rounded;
      case 'tension_arterielle':
      case 'tension_systolique':
        return Icons.speed_rounded;
      case 'temperature':
        return Icons.thermostat_rounded;
      case 'spo2':
        return Icons.air_rounded;
      case 'glycemie':
        return Icons.water_drop_rounded;
      case 'poids':
        return Icons.monitor_weight_rounded;
      default:
        return Icons.monitor_heart_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _niveauColor;
    final date = vital.mesureA.toLocal();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')} '
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kCardRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_typeIcon, color: color, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vital.displayTypeLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: _kTextPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  dateStr,
                  style: const TextStyle(fontSize: 11, color: _kTextSecondary),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${vital.valeurAffichee} ${vital.displayUnite}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  vital.niveauAlerte == 'normal' ||
                          vital.niveauAlerte == 'aucune_donnee'
                      ? 'Normal'
                      : vital.niveauAlerte == 'warning' ||
                            vital.niveauAlerte == 'attention'
                      ? 'Attention'
                      : 'Urgent',
                  style: TextStyle(
                    fontSize: 10,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// AUCUNE MESURE
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyMesures extends StatelessWidget {
  final VoidCallback onAjouter;

  const _EmptyMesures({required this.onAjouter});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_kCardRadius),
        border: Border.all(color: _kBorder),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.monitor_heart_outlined,
            size: 48,
            color: Color(0xFF9CA3AF),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucune mesure enregistrée',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: _kTextSecondary,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Commencez par ajouter vos premières constantes vitales.',
            style: TextStyle(fontSize: 12, color: _kTextSecondary),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          TextButton.icon(
            onPressed: onAjouter,
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Ajouter une mesure'),
            style: TextButton.styleFrom(foregroundColor: _kPrimary),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// ACTIONS RAPIDES
// ─────────────────────────────────────────────────────────────────────────────

class _ActionsRapides extends StatelessWidget {
  final PatientDashboardModel dashboard;

  const _ActionsRapides({required this.dashboard});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _ActionItem(
        icon: Icons.history_rounded,
        label: 'Historique',
        color: _kPrimary,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PatientHistoryPage()),
        ),
      ),
      _ActionItem(
        icon: Icons.warning_amber_rounded,
        label: 'Alertes',
        color: dashboard.nbAlertesCritiques > 0 ? _kDanger : _kWarning,
        badge: dashboard.nbAlertesTotal > 0
            ? '${dashboard.nbAlertesTotal}'
            : null,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PatientAlertsPage()),
        ),
      ),
      _ActionItem(
        icon: Icons.person_rounded,
        label: 'Profil médical',
        color: _kSuccess,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const EditPatientProfilePage()),
        ),
      ),
      _ActionItem(
        icon: Icons.search_rounded,
        label: 'Trouver un médecin',
        color: const Color(0xFF8B5CF6),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const PatientRechercheMedecinPage(),
          ),
        ),
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 2.2,
      ),
      itemCount: actions.length,
      itemBuilder: (_, i) => actions[i],
    );
  }
}

class _ActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final String? badge;
  final VoidCallback onTap;

  const _ActionItem({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(_kCardRadius),
          border: Border.all(color: _kBorder),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                if (badge != null)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: _kDanger,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          fontSize: 8,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _kTextPrimary,
                ),
                maxLines: 2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// TITRE DE SECTION
// ─────────────────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _SectionTitle({required this.title, this.actionLabel, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: _kTextPrimary,
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            child: Text(
              actionLabel!,
              style: const TextStyle(
                color: _kPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }
}
