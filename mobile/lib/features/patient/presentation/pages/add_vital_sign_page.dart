import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import '../../../../injection_container.dart';

/// Page d'ajout de constante vitale — saisie manuelle complète
/// avec validation médicale et appel API réel.
class AddVitalSignPage extends StatelessWidget {
  const AddVitalSignPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<PatientBloc>(),
      child: const _AddVitalSignView(),
    );
  }
}

class _AddVitalSignView extends StatefulWidget {
  const _AddVitalSignView();

  @override
  State<_AddVitalSignView> createState() => _AddVitalSignViewState();
}

class _AddVitalSignViewState extends State<_AddVitalSignView> {
  final _formKey = GlobalKey<FormState>();

  // Type sélectionné — valeurs identiques aux types backend
  String _selectedType = 'frequence_cardiaque';

  final _valeurCtrl = TextEditingController();
  final _valeurSecCtrl = TextEditingController(); // pour tension diastolique
  final _notesCtrl = TextEditingController();

  static const _types = [
    _TypeEntry(
      'frequence_cardiaque',
      'Fréquence cardiaque',
      'bpm',
      Icons.favorite_rounded,
    ),
    _TypeEntry(
      'tension_arterielle',
      'Tension artérielle',
      'mmHg',
      Icons.speed_rounded,
    ),
    _TypeEntry('temperature', 'Température', '°C', Icons.thermostat_rounded),
    _TypeEntry('spo2', 'Saturation O₂ (SpO2)', '%', Icons.air_rounded),
    _TypeEntry('glycemie', 'Glycémie', 'mmol/L', Icons.water_drop_rounded),
  ];

  _TypeEntry get _currentType =>
      _types.firstWhere((t) => t.value == _selectedType);

  bool get _isTension => _selectedType == 'tension_arterielle';

  @override
  void dispose() {
    _valeurCtrl.dispose();
    _valeurSecCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  // ── Validation médicale ────────────────────────────────────────────────────

  String? _validateValeur(String? v) {
    if (v == null || v.trim().isEmpty) return 'Valeur obligatoire';
    final val = double.tryParse(v.replaceAll(',', '.'));
    if (val == null) return 'Nombre invalide';

    switch (_selectedType) {
      case 'frequence_cardiaque':
        if (val < 30 || val > 250) return 'Attendu entre 30 et 250 bpm';
        break;
      case 'tension_arterielle':
        if (val < 50 || val > 300) return 'Systolique entre 50 et 300 mmHg';
        break;
      case 'temperature':
        if (val < 34.0 || val > 42.5) return 'Attendu entre 34 et 42,5 °C';
        break;
      case 'spo2':
        if (val < 50 || val > 100) return 'Attendu entre 50 et 100 %';
        break;
      case 'glycemie':
        if (val < 1.0 || val > 50.0) return 'Attendu entre 1 et 50 mmol/L';
        break;
    }
    return null;
  }

  String? _validateValeurSec(String? v) {
    if (!_isTension) return null;
    if (v == null || v.trim().isEmpty) return 'Valeur diastolique obligatoire';
    final val = double.tryParse(v.replaceAll(',', '.'));
    if (val == null) return 'Nombre invalide';
    if (val < 30 || val > 200) return 'Diastolique entre 30 et 200 mmHg';
    return null;
  }

  // ── Soumission ─────────────────────────────────────────────────────────────

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final valPrimaire = double.parse(_valeurCtrl.text.replaceAll(',', '.'));

    final donnees = <String, dynamic>{
      'type': _selectedType,
      'valeur_primaire': valPrimaire,
      'unite': _currentType.unit,
      'source': 'saisie_manuelle',
      if (_notesCtrl.text.trim().isNotEmpty) 'notes': _notesCtrl.text.trim(),
    };

    if (_isTension && _valeurSecCtrl.text.trim().isNotEmpty) {
      donnees['valeur_secondaire'] = double.parse(
        _valeurSecCtrl.text.replaceAll(',', '.'),
      );
    }

    context.read<PatientBloc>().add(SubmitVitalSign(donnees));
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return BlocListener<PatientBloc, PatientState>(
      listener: (context, state) {
        if (state is PatientSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.success,
            ),
          );
          Navigator.of(context).pop(true); // retourne true = rafraîchir
        } else if (state is PatientError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppColors.danger,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('Ajouter une mesure'),
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
        ),
        body: BlocBuilder<PatientBloc, PatientState>(
          builder: (context, state) {
            final isLoading = state is PatientLoading;
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Sélecteur type ──────────────────────────────────────
                    const _SectionTitle(title: 'Type de constante'),
                    const SizedBox(height: 12),
                    _TypeSelector(
                      types: _types,
                      selected: _selectedType,
                      onChanged: (v) => setState(() {
                        _selectedType = v;
                        _valeurCtrl.clear();
                        _valeurSecCtrl.clear();
                      }),
                    ),

                    const SizedBox(height: 24),

                    // ── Saisie valeur ───────────────────────────────────────
                    const _SectionTitle(title: 'Valeur mesurée'),
                    const SizedBox(height: 12),

                    if (_isTension) ...[
                      // Tension : 2 champs
                      Row(
                        children: [
                          Expanded(
                            child: _VitalTextField(
                              controller: _valeurCtrl,
                              label: 'Systolique',
                              unit: 'mmHg',
                              validator: _validateValeur,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _VitalTextField(
                              controller: _valeurSecCtrl,
                              label: 'Diastolique',
                              unit: 'mmHg',
                              validator: _validateValeurSec,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ex : 120 / 80 mmHg',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ] else ...[
                      _VitalTextField(
                        controller: _valeurCtrl,
                        label: 'Valeur',
                        unit: _currentType.unit,
                        validator: _validateValeur,
                        hint: _hintForType(_selectedType),
                      ),
                    ],

                    const SizedBox(height: 24),

                    // ── Notes optionnelles ──────────────────────────────────
                    const _SectionTitle(title: 'Notes (optionnel)'),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _notesCtrl,
                      maxLines: 3,
                      decoration: _inputDeco(
                        label: 'Notes',
                        hint: 'Contexte de la mesure…',
                      ),
                    ),

                    const SizedBox(height: 32),

                    // ── Bouton ──────────────────────────────────────────────
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: isLoading
                            ? const SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Text(
                                'Enregistrer la mesure',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String _hintForType(String type) {
    switch (type) {
      case 'frequence_cardiaque':
        return 'Ex : 72';
      case 'temperature':
        return 'Ex : 37,2';
      case 'spo2':
        return 'Ex : 98';
      case 'glycemie':
        return 'Ex : 5,5';
      default:
        return '';
    }
  }

  InputDecoration _inputDeco({
    required String label,
    String? hint,
    String? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }
}

// ── Widgets internes ──────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  const _SectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }
}

class _TypeEntry {
  final String value;
  final String label;
  final String unit;
  final IconData icon;

  const _TypeEntry(this.value, this.label, this.unit, this.icon);
}

class _TypeSelector extends StatelessWidget {
  final List<_TypeEntry> types;
  final String selected;
  final ValueChanged<String> onChanged;

  const _TypeSelector({
    required this.types,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: types.map((t) {
        final isSelected = t.value == selected;
        return GestureDetector(
          onTap: () => onChanged(t.value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  t.icon,
                  size: 18,
                  color: isSelected ? Colors.white : AppColors.textSecondary,
                ),
                const SizedBox(width: 8),
                Text(
                  t.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: isSelected ? Colors.white : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _VitalTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String unit;
  final String? hint;
  final String? Function(String?)? validator;

  const _VitalTextField({
    required this.controller,
    required this.label,
    required this.unit,
    this.hint,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: unit,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
