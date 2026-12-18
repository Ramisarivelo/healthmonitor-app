import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../data/models/dashboard_medecin_models.dart';
import '../bloc/dashboard_medecin_bloc.dart';
import '../bloc/dashboard_medecin_event.dart';
import '../bloc/dashboard_medecin_state.dart';

// ─────────────────────────────────────────────────────────────────────────────
//  CONSTANTES UI
// ─────────────────────────────────────────────────────────────────────────────

const Color _teal = Color(0xFF0D9488);
const Color _tealDark = Color(0xFF0F766E);
const Color _tealLight = Color(0xFFCCFBF1);
const Color _tealBg = Color(0xFFF0FDFA);

// Couleurs des 3 niveaux d'alerte
const Color _normalColor = AppColors.success;
const Color _avertissementColor = AppColors.warning;
const Color _urgenceColor = AppColors.danger;

// ─────────────────────────────────────────────────────────────────────────────
//  DÉFINITIONS DES 5 TYPES VITAUX
// ─────────────────────────────────────────────────────────────────────────────

class _TypeDef {
  final String type;
  final String label;
  final String unite;
  final IconData icon;
  final bool hasTension; // tension artérielle = 2 valeurs primaire + secondaire
  final String hint; // aide contextuelle

  const _TypeDef({
    required this.type,
    required this.label,
    required this.unite,
    required this.icon,
    this.hasTension = false,
    required this.hint,
  });
}

const List<_TypeDef> _types = [
  _TypeDef(
    type: 'frequence_cardiaque',
    label: 'Fréquence cardiaque',
    unite: 'bpm',
    icon: Icons.favorite_rounded,
    hint: 'Plage adulte au repos : 60–100 bpm',
  ),
  _TypeDef(
    type: 'tension_arterielle',
    label: 'Tension artérielle',
    unite: 'mmHg',
    icon: Icons.speed_rounded,
    hasTension: true,
    hint: 'Format : Systolique / Diastolique (ex : 120/80)',
  ),
  _TypeDef(
    type: 'temperature',
    label: 'Température',
    unite: '°C',
    icon: Icons.thermostat_rounded,
    hint: 'Normale adulte : 36,5–37,5 °C',
  ),
  _TypeDef(
    type: 'spo2',
    label: 'Saturation O₂ (SpO2)',
    unite: '%',
    icon: Icons.air_rounded,
    hint: 'Normale : ≥ 95 %',
  ),
  _TypeDef(
    type: 'glycemie',
    label: 'Glycémie',
    unite: 'mmol/L',
    icon: Icons.water_drop_rounded,
    hint: 'À jeun normale : 3,9–5,5 mmol/L',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  MODÈLE LOCAL D'ÉDITION
//  Pour chaque type : 6 TextEditingControllers (min/max × 3 niveaux)
//  + 6 pour la tension secondaire (diastolique)
// ─────────────────────────────────────────────────────────────────────────────

class _SeuilEditing {
  final String type;

  // Primaire : niveau normal
  final TextEditingController normalMin;
  final TextEditingController normalMax;

  // Primaire : niveau avertissement
  final TextEditingController avertMin;
  final TextEditingController avertMax;

  // Primaire : niveau urgence
  final TextEditingController urgenceMin;
  final TextEditingController urgenceMax;

  // Secondaire (diastolique, uniquement pour tension artérielle)
  final TextEditingController normalMinSec;
  final TextEditingController normalMaxSec;
  final TextEditingController avertMinSec;
  final TextEditingController avertMaxSec;
  final TextEditingController urgenceMinSec;
  final TextEditingController urgenceMaxSec;

  _SeuilEditing({required this.type})
    : normalMin = TextEditingController(),
      normalMax = TextEditingController(),
      avertMin = TextEditingController(),
      avertMax = TextEditingController(),
      urgenceMin = TextEditingController(),
      urgenceMax = TextEditingController(),
      normalMinSec = TextEditingController(),
      normalMaxSec = TextEditingController(),
      avertMinSec = TextEditingController(),
      avertMaxSec = TextEditingController(),
      urgenceMinSec = TextEditingController(),
      urgenceMaxSec = TextEditingController();

  void fillFrom(SeuilVital s) {
    _set(normalMin, s.normalMin);
    _set(normalMax, s.normalMax);
    _set(avertMin, s.avertissementMin);
    _set(avertMax, s.avertissementMax);
    _set(urgenceMin, s.urgenceMin);
    _set(urgenceMax, s.urgenceMax);
    _set(normalMinSec, s.normalMinSec);
    _set(normalMaxSec, s.normalMaxSec);
    _set(avertMinSec, s.avertissementMinSec);
    _set(avertMaxSec, s.avertissementMaxSec);
    _set(urgenceMinSec, s.urgenceMinSec);
    _set(urgenceMaxSec, s.urgenceMaxSec);
  }

  void _set(TextEditingController c, double? v) {
    if (v == null) return;
    c.text = (v == v.truncateToDouble())
        ? v.toStringAsFixed(0)
        : v.toStringAsFixed(1);
  }

  double? _parse(TextEditingController c) {
    final t = c.text.replaceAll(',', '.').trim();
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }

  SeuilVital toSeuilVital() => SeuilVital(
    type: type,
    normalMin: _parse(normalMin),
    normalMax: _parse(normalMax),
    avertissementMin: _parse(avertMin),
    avertissementMax: _parse(avertMax),
    urgenceMin: _parse(urgenceMin),
    urgenceMax: _parse(urgenceMax),
    normalMinSec: _parse(normalMinSec),
    normalMaxSec: _parse(normalMaxSec),
    avertissementMinSec: _parse(avertMinSec),
    avertissementMaxSec: _parse(avertMaxSec),
    urgenceMinSec: _parse(urgenceMinSec),
    urgenceMaxSec: _parse(urgenceMaxSec),
  );

  void dispose() {
    normalMin.dispose();
    normalMax.dispose();
    avertMin.dispose();
    avertMax.dispose();
    urgenceMin.dispose();
    urgenceMax.dispose();
    normalMinSec.dispose();
    normalMaxSec.dispose();
    avertMinSec.dispose();
    avertMaxSec.dispose();
    urgenceMinSec.dispose();
    urgenceMaxSec.dispose();
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  WIDGET PRINCIPAL
// ─────────────────────────────────────────────────────────────────────────────

class AjusterSeuilsPage extends StatefulWidget {
  final String patientId;

  const AjusterSeuilsPage({super.key, required this.patientId});

  @override
  State<AjusterSeuilsPage> createState() => _AjusterSeuilsPageState();
}

class _AjusterSeuilsPageState extends State<AjusterSeuilsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  // Un _SeuilEditing par type vital (même ordre que _types)
  late final Map<String, _SeuilEditing> _editing;

  // Erreurs de validation par type
  final Map<String, String?> _errors = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _types.length, vsync: this);

    // Initialiser les contrôleurs
    _editing = {for (final t in _types) t.type: _SeuilEditing(type: t.type)};

    // Si le BLoC a déjà chargé les seuils, les préremplir immédiatement
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final state = context.read<DashboardMedecinBloc>().state;
      if (state is SeuilsLoaded) {
        _fillFromState(state.seuils);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    for (final e in _editing.values) {
      e.dispose();
    }
    super.dispose();
  }

  void _fillFromState(List<SeuilVital> seuils) {
    for (final s in seuils) {
      _editing[s.type]?.fillFrom(s);
    }
    if (mounted) setState(() {});
  }

  // ── Validation croisée ──────────────────────────────────────────────────────

  /// Vérifie que min ≤ max et que urgence < avertissement < normal (pour min)
  /// et normal < avertissement < urgence (pour max)
  String? _validateSeuils(_SeuilEditing e, bool isTension) {
    double? parse(TextEditingController c) {
      final t = c.text.replaceAll(',', '.').trim();
      return t.isEmpty ? null : double.tryParse(t);
    }

    // Vérifier que les valeurs numériques sont valides
    final controllers = [
      e.normalMin,
      e.normalMax,
      e.avertMin,
      e.avertMax,
      e.urgenceMin,
      e.urgenceMax,
    ];
    for (final c in controllers) {
      final t = c.text.trim();
      if (t.isNotEmpty && double.tryParse(t.replaceAll(',', '.')) == null) {
        return 'Valeur numérique invalide détectée.';
      }
    }

    final nMin = parse(e.normalMin);
    final nMax = parse(e.normalMax);
    final aMin = parse(e.avertMin);
    final aMax = parse(e.avertMax);
    final uMin = parse(e.urgenceMin);
    final uMax = parse(e.urgenceMax);

    // min ≤ max pour chaque niveau
    if (nMin != null && nMax != null && nMin > nMax) {
      return 'Normal : le minimum doit être ≤ au maximum.';
    }
    if (aMin != null && aMax != null && aMin > aMax) {
      return 'Avertissement : le minimum doit être ≤ au maximum.';
    }
    if (uMin != null && uMax != null && uMin > uMax) {
      return 'Urgence : le minimum doit être ≤ au maximum.';
    }

    // Cohérence logique : urgence ≤ avertissement ≤ normal (pour les min)
    if (uMin != null && aMin != null && uMin > aMin) {
      return 'Le minimum urgence doit être ≤ au minimum avertissement.';
    }
    if (aMin != null && nMin != null && aMin > nMin) {
      return 'Le minimum avertissement doit être ≤ au minimum normal.';
    }

    // Cohérence logique : normal ≤ avertissement ≤ urgence (pour les max)
    if (nMax != null && aMax != null && nMax > aMax) {
      return 'Le maximum normal doit être ≤ au maximum avertissement.';
    }
    if (aMax != null && uMax != null && aMax > uMax) {
      return 'Le maximum avertissement doit être ≤ au maximum urgence.';
    }

    // Tension : secondaire si tension
    if (isTension) {
      final secControllers = [
        e.normalMinSec,
        e.normalMaxSec,
        e.avertMinSec,
        e.avertMaxSec,
        e.urgenceMinSec,
        e.urgenceMaxSec,
      ];
      for (final c in secControllers) {
        final t = c.text.trim();
        if (t.isNotEmpty && double.tryParse(t.replaceAll(',', '.')) == null) {
          return 'Valeur diastolique invalide.';
        }
      }
    }

    return null;
  }

  bool _validateAll() {
    _errors.clear();
    bool ok = true;
    for (final t in _types) {
      final e = _editing[t.type]!;
      final err = _validateSeuils(e, t.hasTension);
      if (err != null) {
        _errors[t.type] = err;
        ok = false;
      }
    }
    return ok;
  }

  // ── Sauvegarde ──────────────────────────────────────────────────────────────

  void _save() {
    if (!_validateAll()) {
      setState(() {});
      // Aller sur le premier onglet en erreur
      for (int i = 0; i < _types.length; i++) {
        if (_errors[_types[i].type] != null) {
          _tabController.animateTo(i);
          break;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Corrigez les erreurs avant d\'enregistrer.'),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final seuils = _types.map((t) => _editing[t.type]!.toSeuilVital()).toList();

    context.read<DashboardMedecinBloc>().add(
      SaveSeuils(patientId: widget.patientId, seuils: seuils),
    );
  }

  void _resetDefaults() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Réinitialiser les valeurs'),
        content: const Text(
          'Remettre les valeurs par défaut médicales pour tous les types ?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              setState(() {
                for (final t in _types) {
                  _editing[t.type]!.fillFrom(SeuilVital.defaults(t.type));
                }
                _errors.clear();
              });
            },
            child: const Text('Réinitialiser'),
          ),
        ],
      ),
    );
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashboardMedecinBloc, DashboardMedecinState>(
      listener: (ctx, state) {
        if (state is SeuilsLoaded) {
          _fillFromState(state.seuils);
        } else if (state is DashboardMedecinSuccess) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
            ),
          );
          Navigator.of(ctx).pop(true);
        } else if (state is DashboardMedecinError) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.danger,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (ctx, state) {
        final isLoading = state is DashboardMedecinLoading;

        return Scaffold(
          backgroundColor: _tealBg,
          appBar: _buildAppBar(isLoading),
          body: Column(
            children: [
              // ── Bandeau d'info ──────────────────────────────────────────
              _InfoBanner(),

              // ── Tab bar ─────────────────────────────────────────────────
              _buildTabBar(),

              // ── Contenu ─────────────────────────────────────────────────
              Expanded(
                child: isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: _teal),
                      )
                    : TabBarView(
                        controller: _tabController,
                        children: _types
                            .map(
                              (t) => _TypeTab(
                                typeDef: t,
                                editing: _editing[t.type]!,
                                error: _errors[t.type],
                                onChanged: () =>
                                    setState(() => _errors.remove(t.type)),
                              ),
                            )
                            .toList(),
                      ),
              ),

              // ── Bouton sauvegarder ──────────────────────────────────────
              _buildSaveBar(isLoading),
            ],
          ),
        );
      },
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────

  AppBar _buildAppBar(bool isLoading) {
    return AppBar(
      backgroundColor: _tealDark,
      foregroundColor: Colors.white,
      elevation: 0,
      title: const Text(
        'Ajuster les seuils d\'alerte',
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.restore_rounded),
          tooltip: 'Valeurs par défaut',
          onPressed: isLoading ? null : _resetDefaults,
        ),
      ],
    );
  }

  // ── Tab bar ─────────────────────────────────────────────────────────────────

  Widget _buildTabBar() {
    return Container(
      color: _tealDark,
      child: TabBar(
        controller: _tabController,
        isScrollable: true,
        indicatorColor: Colors.white,
        indicatorWeight: 3,
        labelColor: Colors.white,
        unselectedLabelColor: Colors.white54,
        labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 12),
        tabs: _types.map((t) {
          final hasError = _errors[t.type] != null;
          return Tab(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(t.icon, size: 15),
                const SizedBox(width: 6),
                Text(t.label.split(' ').first),
                if (hasError) ...[
                  const SizedBox(width: 5),
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.danger,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Barre de sauvegarde ─────────────────────────────────────────────────────

  Widget _buildSaveBar(bool isLoading) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : _save,
            icon: isLoading
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              isLoading ? 'Enregistrement…' : 'Enregistrer tous les seuils',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: _teal,
              foregroundColor: Colors.white,
              disabledBackgroundColor: _teal.withValues(alpha: 0.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ONGLET D'UN TYPE VITAL
// ─────────────────────────────────────────────────────────────────────────────

class _TypeTab extends StatelessWidget {
  final _TypeDef typeDef;
  final _SeuilEditing editing;
  final String? error;
  final VoidCallback onChanged;

  const _TypeTab({
    required this.typeDef,
    required this.editing,
    required this.error,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── En-tête type vital ──────────────────────────────────────────
          _TypeHeader(typeDef: typeDef),
          const SizedBox(height: 16),

          // ── Erreur globale pour ce type ─────────────────────────────────
          if (error != null) ...[
            _ErrorBanner(message: error!),
            const SizedBox(height: 12),
          ],

          // ── Niveau NORMAL ───────────────────────────────────────────────
          _NiveauCard(
            niveau: 'normal',
            label: 'Normal',
            icon: Icons.check_circle_rounded,
            color: _normalColor,
            description: 'Paramètre dans la plage physiologique attendue.',
            unite: typeDef.unite,
            isTension: typeDef.hasTension,
            minCtrl: editing.normalMin,
            maxCtrl: editing.normalMax,
            minSecCtrl: editing.normalMinSec,
            maxSecCtrl: editing.normalMaxSec,
            onChanged: onChanged,
          ),
          const SizedBox(height: 12),

          // ── Niveau AVERTISSEMENT ────────────────────────────────────────
          _NiveauCard(
            niveau: 'avertissement',
            label: 'Avertissement',
            icon: Icons.warning_amber_rounded,
            color: _avertissementColor,
            description:
                'Valeur en dehors de la normale — surveillance accrue requise.',
            unite: typeDef.unite,
            isTension: typeDef.hasTension,
            minCtrl: editing.avertMin,
            maxCtrl: editing.avertMax,
            minSecCtrl: editing.avertMinSec,
            maxSecCtrl: editing.avertMaxSec,
            onChanged: onChanged,
          ),
          const SizedBox(height: 12),

          // ── Niveau URGENCE ──────────────────────────────────────────────
          _NiveauCard(
            niveau: 'urgence',
            label: 'Urgence',
            icon: Icons.error_rounded,
            color: _urgenceColor,
            description:
                'Valeur critique — alerte immédiate envoyée au médecin et à la famille.',
            unite: typeDef.unite,
            isTension: typeDef.hasTension,
            minCtrl: editing.urgenceMin,
            maxCtrl: editing.urgenceMax,
            minSecCtrl: editing.urgenceMinSec,
            maxSecCtrl: editing.urgenceMaxSec,
            onChanged: onChanged,
          ),
          const SizedBox(height: 12),

          // ── Aide contextuelle ───────────────────────────────────────────
          _HintBox(hint: typeDef.hint),
          const SizedBox(height: 8),

          // ── Schéma logique ──────────────────────────────────────────────
          _LogiqueSchema(isTension: typeDef.hasTension),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CARTE D'UN NIVEAU (normal / avertissement / urgence)
// ─────────────────────────────────────────────────────────────────────────────

class _NiveauCard extends StatelessWidget {
  final String niveau;
  final String label;
  final IconData icon;
  final Color color;
  final String description;
  final String unite;
  final bool isTension;
  final TextEditingController minCtrl;
  final TextEditingController maxCtrl;
  final TextEditingController minSecCtrl;
  final TextEditingController maxSecCtrl;
  final VoidCallback onChanged;

  const _NiveauCard({
    required this.niveau,
    required this.label,
    required this.icon,
    required this.color,
    required this.description,
    required this.unite,
    required this.isTension,
    required this.minCtrl,
    required this.maxCtrl,
    required this.minSecCtrl,
    required this.maxSecCtrl,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête du niveau
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(14),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: color, size: 18),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      description,
                      style: TextStyle(
                        color: color.withValues(alpha: 0.7),
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Champs min / max
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Ligne primaire
                _FieldRow(
                  labelMin: isTension ? 'Systolique min' : 'Minimum',
                  labelMax: isTension ? 'Systolique max' : 'Maximum',
                  unite: unite,
                  color: color,
                  minCtrl: minCtrl,
                  maxCtrl: maxCtrl,
                  onChanged: onChanged,
                ),

                // Ligne secondaire (diastolique) — tension seulement
                if (isTension) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        height: 1,
                        width: 24,
                        color: color.withValues(alpha: 0.2),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Diastolique',
                        style: TextStyle(
                          fontSize: 11,
                          color: color.withValues(alpha: 0.6),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Expanded(
                        child: Container(
                          height: 1,
                          color: color.withValues(alpha: 0.2),
                          margin: const EdgeInsets.only(left: 6),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _FieldRow(
                    labelMin: 'Diastolique min',
                    labelMax: 'Diastolique max',
                    unite: 'mmHg',
                    color: color,
                    minCtrl: minSecCtrl,
                    maxCtrl: maxSecCtrl,
                    onChanged: onChanged,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  RANGÉE MIN / MAX
// ─────────────────────────────────────────────────────────────────────────────

class _FieldRow extends StatelessWidget {
  final String labelMin;
  final String labelMax;
  final String unite;
  final Color color;
  final TextEditingController minCtrl;
  final TextEditingController maxCtrl;
  final VoidCallback onChanged;

  const _FieldRow({
    required this.labelMin,
    required this.labelMax,
    required this.unite,
    required this.color,
    required this.minCtrl,
    required this.maxCtrl,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SeuilField(
            label: labelMin,
            unite: unite,
            controller: minCtrl,
            color: color,
            isMin: true,
            onChanged: onChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Column(
            children: [
              Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: color.withValues(alpha: 0.5),
              ),
              Text(
                'à',
                style: TextStyle(
                  fontSize: 10,
                  color: color.withValues(alpha: 0.5),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _SeuilField(
            label: labelMax,
            unite: unite,
            controller: maxCtrl,
            color: color,
            isMin: false,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  CHAMP DE SAISIE D'UN SEUIL
// ─────────────────────────────────────────────────────────────────────────────

class _SeuilField extends StatelessWidget {
  final String label;
  final String unite;
  final TextEditingController controller;
  final Color color;
  final bool isMin;
  final VoidCallback onChanged;

  const _SeuilField({
    required this.label,
    required this.unite,
    required this.controller,
    required this.color,
    required this.isMin,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          onChanged: (_) => onChanged(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 15,
            color: color,
          ),
          decoration: InputDecoration(
            suffixText: unite,
            suffixStyle: TextStyle(
              color: color.withValues(alpha: 0.6),
              fontSize: 11,
            ),
            hintText: '–',
            hintStyle: const TextStyle(
              color: AppColors.textTertiary,
              fontSize: 14,
            ),
            filled: true,
            fillColor: color.withValues(alpha: 0.05),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: color.withValues(alpha: 0.3)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: color.withValues(alpha: 0.2)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: color, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 12,
            ),
            isDense: true,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  WIDGETS UTILITAIRES
// ─────────────────────────────────────────────────────────────────────────────

class _TypeHeader extends StatelessWidget {
  final _TypeDef typeDef;

  const _TypeHeader({required this.typeDef});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_tealDark, _teal],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(typeDef.icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  typeDef.label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Unité : ${typeDef.unite}',
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          // 3 pastilles niveaux
          const Column(
            children: [
              _LevelDot(color: _normalColor, label: 'N'),
              SizedBox(height: 3),
              _LevelDot(color: _avertissementColor, label: 'A'),
              SizedBox(height: 3),
              _LevelDot(color: _urgenceColor, label: 'U'),
            ],
          ),
        ],
      ),
    );
  }
}

class _LevelDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LevelDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white54),
      ),
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;

  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.dangerLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.4)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.danger, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _HintBox extends StatelessWidget {
  final String hint;

  const _HintBox({required this.hint});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _tealLight.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _teal.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: _teal, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              hint,
              style: const TextStyle(color: _tealDark, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _LogiqueSchema extends StatelessWidget {
  final bool isTension;

  const _LogiqueSchema({required this.isTension});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Logique de déclenchement',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          const _LogiqueRow(
            color: _urgenceColor,
            label: 'Urgence',
            desc: 'valeur < min urgence  ou  valeur > max urgence',
          ),
          const SizedBox(height: 4),
          const _LogiqueRow(
            color: _avertissementColor,
            label: 'Avertissement',
            desc: 'valeur < min avert.  ou  valeur > max avert.',
          ),
          const SizedBox(height: 4),
          const _LogiqueRow(
            color: _normalColor,
            label: 'Normal',
            desc: 'min normal ≤ valeur ≤ max normal',
          ),
          if (isTension) ...[
            const Divider(height: 14),
            const Text(
              '⚠ Pour la tension, les seuils s\'appliquent séparément à la valeur systolique et diastolique.',
              style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
            ),
          ],
        ],
      ),
    );
  }
}

class _LogiqueRow extends StatelessWidget {
  final Color color;
  final String label;
  final String desc;

  const _LogiqueRow({
    required this.color,
    required this.label,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 8,
          height: 8,
          margin: const EdgeInsets.only(top: 3),
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: '$label : ',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                TextSpan(
                  text: desc,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: _tealDark,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
      child: const Row(
        children: [
          Icon(
            Icons.medical_services_outlined,
            color: Colors.white70,
            size: 16,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ces seuils sont personnalisés pour ce patient. '
              'Ils déclenchent les alertes automatiques du système.',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
