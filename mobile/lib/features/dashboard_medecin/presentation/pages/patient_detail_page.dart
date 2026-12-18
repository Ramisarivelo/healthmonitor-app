import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../profil_medical/presentation/bloc/profil_medical_bloc.dart';
import '../../../profil_medical/presentation/pages/profil_medical_page.dart';
import '../../../parametres_vitaux/presentation/bloc/parametre_vital_bloc.dart';
import '../../../parametres_vitaux/presentation/pages/parametres_vitaux_page.dart';
import '../../../rapports/presentation/bloc/rapport_bloc.dart';
import '../../../rapports/presentation/pages/rapports_page.dart';
import '../../data/models/dashboard_medecin_models.dart';
import '../bloc/dashboard_medecin_bloc.dart';
import '../bloc/dashboard_medecin_event.dart';
import '../bloc/dashboard_medecin_state.dart';
import 'ajuster_seuils_page.dart';
import '../../../../injection_container.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  ENTRÉE PUBLIQUE
//  Le parent doit fournir un BlocProvider<DashboardMedecinBloc> avec
//  LoadDetailPatient(patientId) déjà dispatché.
// ─────────────────────────────────────────────────────────────────────────────

class PatientDetailPage extends StatelessWidget {
  final String patientId;

  const PatientDetailPage({super.key, required this.patientId});

  static const Color _teal = Color(0xFF0D9488);
  static const Color _tealDark = Color(0xFF0F766E);
  static const Color _tealLight = Color(0xFFCCFBF1);

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardMedecinBloc, DashboardMedecinState>(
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
          // Recharger le détail après une action
          ctx.read<DashboardMedecinBloc>().add(LoadDetailPatient(patientId));
        }
      },
      builder: (ctx, state) {
        if (state is DashboardMedecinLoading) {
          return Scaffold(
            backgroundColor: const Color(0xFFF0FDFA),
            appBar: _buildAppBar(ctx, null),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (state is DetailPatientLoaded) {
          return _PatientDetailView(
            detail: state.detail,
            patientId: patientId,
            teal: _teal,
            tealDark: _tealDark,
            tealLight: _tealLight,
          );
        }

        // État initial — déclencher le chargement
        WidgetsBinding.instance.addPostFrameCallback((_) {
          ctx.read<DashboardMedecinBloc>().add(LoadDetailPatient(patientId));
        });

        return Scaffold(
          backgroundColor: const Color(0xFFF0FDFA),
          appBar: _buildAppBar(ctx, null),
          body: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }

  AppBar _buildAppBar(BuildContext ctx, PatientDetailMedecin? detail) {
    return AppBar(
      backgroundColor: _tealDark,
      foregroundColor: Colors.white,
      elevation: 0,
      title: Text(
        detail != null ? 'Dr. → ${detail.nomComplet}' : 'Détail patient',
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => ctx.read<DashboardMedecinBloc>().add(
            LoadDetailPatient(patientId),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  VUE INTERNE (donnée chargée)
// ─────────────────────────────────────────────────────────────────────────────

class _PatientDetailView extends StatelessWidget {
  final PatientDetailMedecin detail;
  final String patientId;
  final Color teal;
  final Color tealDark;
  final Color tealLight;

  const _PatientDetailView({
    required this.detail,
    required this.patientId,
    required this.teal,
    required this.tealDark,
    required this.tealLight,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0FDFA),
      appBar: AppBar(
        backgroundColor: tealDark,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          detail.nomComplet,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune_rounded),
            tooltip: 'Ajuster les seuils',
            onPressed: () => _openSeuils(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => context.read<DashboardMedecinBloc>().add(
              LoadDetailPatient(patientId),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: teal,
        onRefresh: () async => context.read<DashboardMedecinBloc>().add(
          LoadDetailPatient(patientId),
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── En-tête patient ─────────────────────────────────────────
              _buildHeader(),
              const SizedBox(height: 16),

              // ── Actions rapides médecin ──────────────────────────────────
              _buildActionsRapides(context),
              const SizedBox(height: 20),

              // ── Constantes vitales ───────────────────────────────────────
              _SectionTitle(
                title: 'Dernières constantes vitales',
                icon: Icons.monitor_heart_outlined,
                color: teal,
              ),
              const SizedBox(height: 12),
              _buildConstantesVitales(),
              const SizedBox(height: 20),

              // ── Alertes actives ──────────────────────────────────────────
              if (detail.alertesActives.isNotEmpty) ...[
                _SectionTitle(
                  title: 'Alertes actives (${detail.alertesActives.length})',
                  icon: Icons.warning_amber_rounded,
                  color: AppColors.danger,
                ),
                const SizedBox(height: 12),
                _buildAlertes(context),
                const SizedBox(height: 20),
              ],

              // ── Profil médical ───────────────────────────────────────────
              _SectionTitle(
                title: 'Profil médical',
                icon: Icons.medical_information_outlined,
                color: teal,
              ),
              const SizedBox(height: 12),
              _buildProfilMedical(),
              const SizedBox(height: 20),

              // ── Navigation sections ──────────────────────────────────────
              _SectionTitle(
                title: 'Actions médicales',
                icon: Icons.medical_services_outlined,
                color: teal,
              ),
              const SizedBox(height: 12),
              _buildNavCards(context),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ── En-tête ────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final score = detail.scoreSante;

    Color statutColor;
    String statutLabel;
    switch (detail.statutSurveillance) {
      case 'critique':
        statutColor = AppColors.danger;
        statutLabel = 'Critique';
        break;
      case 'attention':
        statutColor = AppColors.warning;
        statutLabel = 'Attention';
        break;
      default:
        statutColor = AppColors.success;
        statutLabel = 'Stable';
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [tealDark, teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: teal.withValues(alpha: 0.3),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                detail.initialesBadge,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Infos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  detail.nomComplet,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  detail.email,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                if (detail.telephone != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail.telephone!,
                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
                const SizedBox(height: 8),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statutColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statutColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statutLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Score santé
          if (score != null)
            Column(
              children: [
                Text(
                  '$score',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  '/100',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
                const Text(
                  'Score santé',
                  style: TextStyle(color: Colors.white70, fontSize: 10),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ── Actions rapides ────────────────────────────────────────────────────────

  Widget _buildActionsRapides(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.tune_rounded,
        label: 'Seuils',
        color: teal,
        onTap: () => _openSeuils(context),
      ),
      _QuickAction(
        icon: Icons.bar_chart_rounded,
        label: 'Rapport',
        color: AppColors.ai,
        onTap: () => _openRapport(context),
      ),
      _QuickAction(
        icon: Icons.monitor_heart_outlined,
        label: 'Constantes',
        color: AppColors.success,
        onTap: () => _openParametresVitaux(context),
      ),
      _QuickAction(
        icon: Icons.medical_information_outlined,
        label: 'Profil méd.',
        color: AppColors.warning,
        onTap: () => _openProfilMedical(context),
      ),
    ];

    return Row(
      children: actions
          .map(
            (a) => Expanded(
              child: GestureDetector(
                onTap: a.onTap,
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: a.color.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: a.color.withValues(alpha: 0.2)),
                  ),
                  child: Column(
                    children: [
                      Icon(a.icon, color: a.color, size: 22),
                      const SizedBox(height: 6),
                      Text(
                        a.label,
                        style: TextStyle(
                          color: a.color,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── Constantes vitales ─────────────────────────────────────────────────────

  Widget _buildConstantesVitales() {
    final types = [
      const _VitalDef(
        'frequence_cardiaque',
        'Fréquence\ncardiaque',
        Icons.favorite_rounded,
      ),
      const _VitalDef(
        'tension_arterielle',
        'Tension\nartérielle',
        Icons.speed_rounded,
      ),
      const _VitalDef(
        'temperature',
        'Tempé-\nrature',
        Icons.thermostat_rounded,
      ),
      const _VitalDef('spo2', 'Saturation\nO₂', Icons.air_rounded),
      const _VitalDef('glycemie', 'Glycémie', Icons.water_drop_rounded),
    ];

    if (detail.dernieresMesures.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: const Center(
          child: Text(
            'Aucune mesure enregistrée',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      childAspectRatio: 1.1,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: types.map((def) {
        final mesure = detail.dernieresMesures[def.type];
        return _VitalCard(def: def, mesure: mesure);
      }).toList(),
    );
  }

  // ── Alertes actives ────────────────────────────────────────────────────────

  Widget _buildAlertes(BuildContext context) {
    return Column(
      children: detail.alertesActives
          .take(3) // max 3 dans la vue résumé
          .map(
            (a) => _AlerteMiniCard(
              alerte: a,
              onTraiter: (action) => context.read<DashboardMedecinBloc>().add(
                TraiterAlerte(alerteId: a.id, action: action),
              ),
            ),
          )
          .toList(),
    );
  }

  // ── Profil médical ─────────────────────────────────────────────────────────

  Widget _buildProfilMedical() {
    final hasData =
        detail.groupeSanguin != null ||
        detail.sexe != null ||
        detail.poidsKg != null ||
        detail.tailleCm != null ||
        detail.allergies.isNotEmpty ||
        detail.maladiesChroniques.isNotEmpty ||
        detail.medicaments.isNotEmpty;

    if (!hasData) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: AppColors.textTertiary),
            SizedBox(width: 8),
            Text(
              'Profil médical non renseigné.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          // Ligne 1 : données démographiques
          Row(
            children: [
              if (detail.groupeSanguin != null)
                _ProfilChip(
                  icon: Icons.bloodtype_rounded,
                  label: detail.groupeSanguin!,
                  color: AppColors.danger,
                ),
              const SizedBox(width: 8),
              if (detail.sexe != null)
                _ProfilChip(
                  icon: Icons.person_rounded,
                  label: _sexeLabel(detail.sexe!),
                  color: teal,
                ),
              const SizedBox(width: 8),
              if (detail.dateNaissance != null)
                _ProfilChip(
                  icon: Icons.cake_rounded,
                  label: '${_age(detail.dateNaissance!)} ans',
                  color: AppColors.ai,
                ),
            ],
          ),

          if (detail.poidsKg != null || detail.tailleCm != null) ...[
            const Divider(height: 20),
            Row(
              children: [
                if (detail.poidsKg != null)
                  _ProfilInfo(
                    label: 'Poids',
                    value: '${detail.poidsKg!.toStringAsFixed(1)} kg',
                  ),
                if (detail.poidsKg != null && detail.tailleCm != null)
                  const SizedBox(width: 24),
                if (detail.tailleCm != null)
                  _ProfilInfo(
                    label: 'Taille',
                    value: '${detail.tailleCm!.toStringAsFixed(0)} cm',
                  ),
                if (detail.poidsKg != null && detail.tailleCm != null) ...[
                  const SizedBox(width: 24),
                  _ProfilInfo(
                    label: 'IMC',
                    value: _imc(detail.poidsKg!, detail.tailleCm!),
                  ),
                ],
              ],
            ),
          ],

          if (detail.allergies.isNotEmpty) ...[
            const Divider(height: 20),
            _TagSection(
              title: 'Allergies',
              tags: detail.allergies,
              color: AppColors.danger,
            ),
          ],

          if (detail.maladiesChroniques.isNotEmpty) ...[
            const Divider(height: 20),
            _TagSection(
              title: 'Maladies chroniques',
              tags: detail.maladiesChroniques,
              color: AppColors.warning,
            ),
          ],

          if (detail.medicaments.isNotEmpty) ...[
            const Divider(height: 20),
            _TagSection(
              title: 'Médicaments',
              tags: detail.medicaments,
              color: teal,
            ),
          ],
        ],
      ),
    );
  }

  // ── Navigation ──────────────────────────────────────────────────────────────

  Widget _buildNavCards(BuildContext context) {
    return Column(
      children: [
        _NavCard(
          icon: Icons.tune_rounded,
          color: teal,
          title: 'Ajuster les seuils d\'alerte',
          subtitle: 'Personnaliser les seuils normal / attention / urgence',
          onTap: () => _openSeuils(context),
        ),
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.monitor_heart_outlined,
          color: AppColors.success,
          title: 'Historique des constantes',
          subtitle: 'Consulter toutes les mesures vitales',
          onTap: () => _openParametresVitaux(context),
        ),
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.medical_information_outlined,
          color: AppColors.warning,
          title: 'Profil médical complet',
          subtitle: 'Antécédents, allergies, médicaments',
          onTap: () => _openProfilMedical(context),
        ),
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.bar_chart_rounded,
          color: AppColors.ai,
          title: 'Générer un rapport',
          subtitle: 'Export PDF ou Excel pour ce patient',
          onTap: () => _openRapport(context),
        ),
      ],
    );
  }

  // ── Navigations ──────────────────────────────────────────────────────────────

  void _openSeuils(BuildContext context) {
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

  void _openRapport(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<RapportBloc>(),
          child: RapportsPage(patientId: patientId),
        ),
      ),
    );
  }

  void _openParametresVitaux(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<ParametreVitalBloc>(),
          child: ParametresVitauxPage(patientId: patientId),
        ),
      ),
    );
  }

  void _openProfilMedical(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<ProfilMedicalBloc>(),
          child: ProfilMedicalPage(utilisateurId: patientId),
        ),
      ),
    );
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _sexeLabel(String s) {
    switch (s) {
      case 'masculin':
        return 'Homme';
      case 'feminin':
      case 'féminin':
        return 'Femme';
      default:
        return s;
    }
  }

  int _age(DateTime dob) {
    final now = DateTime.now();
    int age = now.year - dob.year;
    if (now.month < dob.month ||
        (now.month == dob.month && now.day < dob.day)) {
      age--;
    }
    return age;
  }

  String _imc(double poids, double taille) {
    final tailleM = taille / 100;
    final imc = poids / (tailleM * tailleM);
    return imc.toStringAsFixed(1);
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
//  WIDGETS ATOMIQUES
// ═══════════════════════════════════════════════════════════════════════════════

class _SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color color;

  const _SectionTitle({
    required this.title,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _VitalDef {
  final String type;
  final String label;
  final IconData icon;
  const _VitalDef(this.type, this.label, this.icon);
}

class _VitalCard extends StatelessWidget {
  final _VitalDef def;
  final dynamic mesure;

  const _VitalCard({required this.def, required this.mesure});

  String get _valeur {
    if (mesure == null) return '—';
    if (mesure is Map<String, dynamic>) {
      final vp = mesure['valeur_primaire'];
      final vs = mesure['valeur_secondaire'];
      if (vs != null && def.type == 'tension_arterielle') {
        final vpN = (vp as num).toDouble();
        final vsN = (vs as num).toDouble();
        return '${vpN.toStringAsFixed(0)}/${vsN.toStringAsFixed(0)}';
      }
      if (vp != null) {
        final v = (vp as num).toDouble();
        if (v == v.roundToDouble()) return v.toStringAsFixed(0);
        return v.toStringAsFixed(1);
      }
    }
    return '—';
  }

  String get _unite {
    if (mesure is Map<String, dynamic>) {
      return mesure['unite']?.toString() ?? '';
    }
    return '';
  }

  Color get _statusColor {
    if (mesure is Map<String, dynamic>) {
      final niveau = mesure['niveau_alerte']?.toString() ?? 'normal';
      switch (niveau) {
        case 'urgence':
          return AppColors.danger;
        case 'avertissement':
          return AppColors.warning;
      }
    }
    return AppColors.success;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(def.icon, color: _statusColor, size: 16),
              Container(
                width: 6,
                height: 6,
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
              Text(
                _valeur,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _statusColor,
                ),
              ),
              if (_unite.isNotEmpty)
                Text(
                  _unite,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.textTertiary,
                  ),
                ),
              Text(
                def.label,
                style: const TextStyle(
                  fontSize: 9,
                  color: AppColors.textSecondary,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlerteMiniCard extends StatelessWidget {
  final AlerteResumeMedecin alerte;
  final void Function(String action) onTraiter;

  const _AlerteMiniCard({required this.alerte, required this.onTraiter});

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
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            alerte.niveau == 'urgence'
                ? Icons.error_rounded
                : Icons.warning_amber_rounded,
            color: _color,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              alerte.message,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (!alerte.isTraitee)
            TextButton(
              onPressed: () => onTraiter('acquitter'),
              style: TextButton.styleFrom(
                foregroundColor: _color,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: const Text('Acquitter', style: TextStyle(fontSize: 11)),
            ),
        ],
      ),
    );
  }
}

class _ProfilChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _ProfilChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfilInfo extends StatelessWidget {
  final String label;
  final String value;
  const _ProfilInfo({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }
}

class _TagSection extends StatelessWidget {
  final String title;
  final List<String> tags;
  final Color color;

  const _TagSection({
    required this.title,
    required this.tags,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: tags
              .map(
                (t) => Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    t,
                    style: TextStyle(
                      color: color,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _NavCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right,
              color: AppColors.textTertiary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickAction {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });
}
