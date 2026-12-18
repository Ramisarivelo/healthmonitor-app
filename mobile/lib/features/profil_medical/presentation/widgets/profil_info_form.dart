import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';
import '../bloc/profil_medical_bloc.dart';
import '../bloc/profil_medical_event.dart';
import '../bloc/profil_medical_state.dart';

class ProfilInfoForm extends StatefulWidget {
  final String utilisateurId;
  final ProfilMedicalModel? profilExistant;

  const ProfilInfoForm({
    super.key,
    required this.utilisateurId,
    this.profilExistant,
  });

  @override
  State<ProfilInfoForm> createState() => _ProfilInfoFormState();
}

class _ProfilInfoFormState extends State<ProfilInfoForm> {
  final _formKey = GlobalKey<FormState>();

  String? _groupeSanguin;
  String? _sexe;
  DateTime? _dateNaissance;
  final _poidsCtrl = TextEditingController();
  final _tailleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final p = widget.profilExistant;
    if (p != null) {
      _groupeSanguin = p.groupeSanguin;
      _sexe = p.sexe;
      _dateNaissance = p.dateNaissance;
      _poidsCtrl.text = p.poidsKg?.toStringAsFixed(1) ?? '';
      _tailleCtrl.text = p.tailleCm?.toStringAsFixed(0) ?? '';
      _notesCtrl.text = p.notesMedicales ?? '';
    }
  }

  @override
  void dispose() {
    _poidsCtrl.dispose();
    _tailleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final profil = ProfilMedicalModel(
      id: widget.profilExistant?.id,
      utilisateurId: widget.utilisateurId,
      groupeSanguin: _groupeSanguin,
      sexe: _sexe,
      dateNaissance: _dateNaissance,
      poidsKg: double.tryParse(_poidsCtrl.text.replaceAll(',', '.')),
      tailleCm: double.tryParse(_tailleCtrl.text.replaceAll(',', '.')),
      notesMedicales: _notesCtrl.text.trim().isEmpty
          ? null
          : _notesCtrl.text.trim(),
      // Conserver les relations existantes
      allergies: widget.profilExistant?.allergies ?? [],
      maladiesChroniques: widget.profilExistant?.maladiesChroniques ?? [],
      medicaments: widget.profilExistant?.medicaments ?? [],
    );

    context.read<ProfilMedicalBloc>().add(
      SaveProfilMedical(
        utilisateurId: widget.utilisateurId,
        profilMedical: profil,
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateNaissance ?? DateTime(1990),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Date de naissance',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateNaissance = picked);
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.profilExistant == null;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isNew
                    ? 'Créer mon profil médical'
                    : 'Modifier les informations',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),

              // Groupe sanguin
              const _SectionLabel(label: 'Groupe sanguin'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ProfilMedicalModel.groupesSanguins.map((g) {
                  final selected = _groupeSanguin == g;
                  return ChoiceChip(
                    label: Text(
                      g,
                      style: TextStyle(
                        color: selected ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.danger,
                    backgroundColor: AppColors.borderLight,
                    onSelected: (_) => setState(() => _groupeSanguin = g),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Sexe
              const _SectionLabel(label: 'Sexe'),
              const SizedBox(height: 8),
              Row(
                children: ProfilMedicalModel.sexesLabels.entries.map((e) {
                  final selected = _sexe == e.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(
                        e.value,
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : AppColors.textPrimary,
                        ),
                      ),
                      selected: selected,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.borderLight,
                      onSelected: (_) => setState(() => _sexe = e.key),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),

              // Date de naissance
              const _SectionLabel(label: 'Date de naissance'),
              const SizedBox(height: 8),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(
                      color: _dateNaissance != null
                          ? AppColors.primary
                          : AppColors.borderLight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _dateNaissance != null
                            ? '${_dateNaissance!.day.toString().padLeft(2, '0')}/'
                                  '${_dateNaissance!.month.toString().padLeft(2, '0')}/'
                                  '${_dateNaissance!.year}'
                            : 'Sélectionner une date',
                        style: TextStyle(
                          color: _dateNaissance != null
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Poids & Taille
              Row(
                children: [
                  Expanded(
                    child: _NumField(
                      ctrl: _poidsCtrl,
                      label: 'Poids',
                      suffix: 'kg',
                      hint: '70',
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        final d = double.tryParse(v.replaceAll(',', '.'));
                        if (d == null || d <= 0 || d > 500) return 'Invalide';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _NumField(
                      ctrl: _tailleCtrl,
                      label: 'Taille',
                      suffix: 'cm',
                      hint: '170',
                      validator: (v) {
                        if (v == null || v.isEmpty) return null;
                        final d = double.tryParse(v.replaceAll(',', '.'));
                        if (d == null || d <= 0 || d > 300) return 'Invalide';
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Notes médicales
              const _SectionLabel(label: 'Notes médicales (optionnel)'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: _deco(label: 'Notes diverses, observations…'),
              ),
              const SizedBox(height: 28),

              // Bouton soumettre
              BlocBuilder<ProfilMedicalBloc, ProfilMedicalState>(
                builder: (ctx, state) {
                  final loading = state is ProfilMedicalLoading;
                  return SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: loading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: loading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              isNew ? 'Créer le profil' : 'Enregistrer',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 15,
                              ),
                            ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _deco({String? label, String? hint, String? suffix}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        filled: true,
        fillColor: Colors.white,
      );
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) => Text(
    label,
    style: const TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: AppColors.textSecondary,
    ),
  );
}

class _NumField extends StatelessWidget {
  final TextEditingController ctrl;
  final String label;
  final String suffix;
  final String hint;
  final String? Function(String?)? validator;

  const _NumField({
    required this.ctrl,
    required this.label,
    required this.suffix,
    required this.hint,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      validator: validator,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        suffixText: suffix,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.borderLight),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }
}
