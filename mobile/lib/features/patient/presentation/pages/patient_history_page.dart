import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import '../../data/models/vital_sign_model.dart';
import '../../../../injection_container.dart';

/// Historique des constantes vitales avec filtres par type et période.
class PatientHistoryPage extends StatelessWidget {
  const PatientHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PatientBloc>()..add(const FetchVitalHistory()),
      child: const _PatientHistoryView(),
    );
  }
}

class _PatientHistoryView extends StatefulWidget {
  const _PatientHistoryView();

  @override
  State<_PatientHistoryView> createState() => _PatientHistoryViewState();
}

class _PatientHistoryViewState extends State<_PatientHistoryView> {
  String? _selectedType; // null = tous
  String _selectedPeriode = '7_jours';

  static const _periodes = [
    _PeriodeEntry('aujourd_hui', "Aujourd'hui"),
    _PeriodeEntry('7_jours', '7 jours'),
    _PeriodeEntry('30_jours', '30 jours'),
  ];

  static const _types = [
    _TypeEntry(null, 'Tous'),
    _TypeEntry('frequence_cardiaque', 'Fréquence cardiaque'),
    _TypeEntry('tension_arterielle', 'Tension artérielle'),
    _TypeEntry('temperature', 'Température'),
    _TypeEntry('spo2', 'Saturation O₂'),
    _TypeEntry('glycemie', 'Glycémie'),
  ];

  void _applyFilters() {
    context.read<PatientBloc>().add(
      FetchVitalHistory(type: _selectedType, periode: _selectedPeriode),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Historique des mesures'),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _applyFilters,
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Filtres ─────────────────────────────────────────────────────
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filtre période
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _periodes.map((p) {
                      final isSelected = p.value == _selectedPeriode;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(p.label),
                          selected: isSelected,
                          selectedColor: AppColors.primaryContainer,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontWeight: isSelected
                                ? FontWeight.w600
                                : FontWeight.normal,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedPeriode = p.value);
                            _applyFilters();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 8),
                // Filtre type
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _types.map((t) {
                      final isSelected = t.value == _selectedType;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(t.label),
                          selected: isSelected,
                          selectedColor: AppColors.primaryContainer,
                          checkmarkColor: AppColors.primary,
                          labelStyle: TextStyle(
                            color: isSelected
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontSize: 12,
                          ),
                          onSelected: (_) {
                            setState(() => _selectedType = t.value);
                            _applyFilters();
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // ── Liste ────────────────────────────────────────────────────────
          Expanded(
            child: BlocConsumer<PatientBloc, PatientState>(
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
                if (state is PatientVitalHistoryLoaded) {
                  if (state.history.isEmpty) {
                    return _buildEmpty();
                  }
                  return RefreshIndicator(
                    onRefresh: () async => _applyFilters(),
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: state.history.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        return _VitalHistoryCard(mesure: state.history[index]);
                      },
                    ),
                  );
                }
                // État initial ou erreur → lancer la requête
                if (state is PatientInitial) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => _applyFilters(),
                  );
                }
                return _buildEmpty();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.monitor_heart_outlined,
            size: 64,
            color: AppColors.textTertiary,
          ),
          SizedBox(height: 16),
          Text(
            'Aucune mesure',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Aucune constante vitale pour cette période.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ── Card mesure ────────────────────────────────────────────────────────────

class _VitalHistoryCard extends StatelessWidget {
  final VitalSignModel mesure;

  const _VitalHistoryCard({required this.mesure});

  Color get _niveauColor {
    switch (mesure.niveauAlerte) {
      case 'urgent':
        return AppColors.danger;
      case 'warning':
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  IconData get _typeIcon {
    switch (mesure.type) {
      case 'frequence_cardiaque':
        return Icons.favorite_rounded;
      case 'tension_arterielle':
        return Icons.speed_rounded;
      case 'temperature':
        return Icons.thermostat_rounded;
      case 'spo2':
        return Icons.air_rounded;
      case 'glycemie':
        return Icons.water_drop_rounded;
      default:
        return Icons.monitor_heart_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final date = mesure.mesureA.toLocal();
    final dateStr =
        '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    final heureStr =
        '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _niveauColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_typeIcon, color: _niveauColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  mesure.typeLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$dateStr à $heureStr',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (mesure.source == 'smartwatch')
                  const Text(
                    '⌚ Smartwatch',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppColors.textTertiary,
                    ),
                  ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${mesure.valeurAffichee} ${mesure.unite}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _niveauColor,
                ),
              ),
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _niveauColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  mesure.niveauAlerte == 'normal'
                      ? 'Normal'
                      : mesure.niveauAlerte == 'warning'
                      ? 'Attention'
                      : 'Urgent',
                  style: TextStyle(
                    fontSize: 11,
                    color: _niveauColor,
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

// ── Helpers internes ──────────────────────────────────────────────────────────

class _PeriodeEntry {
  final String value;
  final String label;
  const _PeriodeEntry(this.value, this.label);
}

class _TypeEntry {
  final String? value;
  final String label;
  const _TypeEntry(this.value, this.label);
}
