import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';
import '../bloc/profil_medical_bloc.dart';
import '../bloc/profil_medical_event.dart';

class AllergieSheet extends StatefulWidget {
  final String profilId;
  final AllergieModel? allergie;

  const AllergieSheet({super.key, required this.profilId, this.allergie});

  @override
  State<AllergieSheet> createState() => _AllergieSheetState();
}

class _AllergieSheetState extends State<AllergieSheet> {
  final _formKey = GlobalKey<FormState>();

  final _substanceCtrl = TextEditingController();
  final _symptomesCtrl = TextEditingController();
  final _urgenceCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String _type = 'autre';
  String _gravite = 'legere';
  bool _bracelet = false;
  bool _confirme = false;
  DateTime? _dateDecouverte;

  bool get _isEdit => widget.allergie != null;

  @override
  void initState() {
    super.initState();
    final a = widget.allergie;
    if (a != null) {
      _substanceCtrl.text = a.substance;
      _symptomesCtrl.text = a.symptomes ?? '';
      _urgenceCtrl.text = a.traitementUrgence ?? '';
      _notesCtrl.text = a.notes ?? '';
      _type = a.typeAllergie;
      _gravite = a.gravite;
      _bracelet = a.porteeBraceletAlerte;
      _confirme = a.confirmeeTest;
      _dateDecouverte = a.dateDecouverte;
    }
  }

  @override
  void dispose() {
    _substanceCtrl.dispose();
    _symptomesCtrl.dispose();
    _urgenceCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final allergie = AllergieModel(
      id: widget.allergie?.id,
      profilMedicalId: widget.profilId,
      substance: _substanceCtrl.text.trim(),
      typeAllergie: _type,
      gravite: _gravite,
      symptomes: _symptomesCtrl.text.trim().isEmpty
          ? null
          : _symptomesCtrl.text.trim(),
      traitementUrgence: _urgenceCtrl.text.trim().isEmpty
          ? null
          : _urgenceCtrl.text.trim(),
      porteeBraceletAlerte: _bracelet,
      dateDecouverte: _dateDecouverte,
      confirmeeTest: _confirme,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    if (_isEdit) {
      context.read<ProfilMedicalBloc>().add(
        UpdateAllergie(profilId: widget.profilId, allergie: allergie),
      );
    } else {
      context.read<ProfilMedicalBloc>().add(
        AddAllergie(profilId: widget.profilId, allergie: allergie),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateDecouverte ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      helpText: 'Date de découverte',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.danger),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateDecouverte = picked);
  }

  @override
  Widget build(BuildContext context) {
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
              const _Handle(),
              const SizedBox(height: 20),
              _SheetTitle(
                icon: Icons.warning_amber_rounded,
                color: AppColors.danger,
                title: _isEdit
                    ? 'Modifier l\'allergie'
                    : 'Ajouter une allergie',
              ),
              const SizedBox(height: 20),

              // Substance (obligatoire)
              TextFormField(
                controller: _substanceCtrl,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Substance obligatoire'
                    : null,
                decoration: _deco(
                  label: 'Substance allergène *',
                  hint: 'ex: Pénicilline, Arachides…',
                ),
              ),
              const SizedBox(height: 14),

              // Type d'allergie
              const _SectionLabel('Type d\'allergie'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: AllergieModel.types.map((t) {
                  final a = AllergieModel(
                    substance: '',
                    typeAllergie: t,
                    gravite: '',
                  );
                  final sel = _type == t;
                  return ChoiceChip(
                    label: Text(
                      a.typeLabel,
                      style: TextStyle(
                        color: sel ? Colors.white : AppColors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                    selected: sel,
                    selectedColor: AppColors.danger,
                    onSelected: (_) => setState(() => _type = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Gravité
              const _SectionLabel('Gravité'),
              const SizedBox(height: 8),
              _GraviteSelector(
                selected: _gravite,
                onChanged: (g) => setState(() => _gravite = g),
              ),
              const SizedBox(height: 14),

              // Symptômes
              TextFormField(
                controller: _symptomesCtrl,
                maxLines: 2,
                decoration: _deco(
                  label: 'Symptômes',
                  hint: 'ex: Urticaire, œdème…',
                ),
              ),
              const SizedBox(height: 14),

              // Traitement d'urgence
              TextFormField(
                controller: _urgenceCtrl,
                decoration: _deco(
                  label: 'Traitement d\'urgence',
                  hint: 'ex: EpiPen, antihistaminique…',
                ),
              ),
              const SizedBox(height: 14),

              // Date de découverte
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.borderLight),
                    borderRadius: BorderRadius.circular(12),
                    color: Colors.white,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_rounded,
                        color: AppColors.danger,
                        size: 16,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _dateDecouverte != null
                            ? 'Découverte le ${_dateDecouverte!.day}/${_dateDecouverte!.month}/${_dateDecouverte!.year}'
                            : 'Date de découverte (optionnel)',
                        style: TextStyle(
                          fontSize: 13,
                          color: _dateDecouverte != null
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Switches
              SwitchListTile.adaptive(
                value: _bracelet,
                onChanged: (v) => setState(() => _bracelet = v),
                title: const Text(
                  'Porte un bracelet d\'alerte',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.danger,
                activeTrackColor: AppColors.danger.withValues(alpha: 0.5),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile.adaptive(
                value: _confirme,
                onChanged: (v) => setState(() => _confirme = v),
                title: const Text(
                  'Allergie confirmée par test médical',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.success,
                activeTrackColor: AppColors.success.withValues(alpha: 0.5),
                contentPadding: EdgeInsets.zero,
              ),
              const SizedBox(height: 8),

              // Notes
              TextFormField(
                controller: _notesCtrl,
                maxLines: 2,
                decoration: _deco(label: 'Notes (optionnel)'),
              ),
              const SizedBox(height: 24),

              _SubmitButton(
                label: _isEdit ? 'Enregistrer' : 'Ajouter',
                color: AppColors.danger,
                onTap: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _deco({String? label, String? hint}) => InputDecoration(
    labelText: label,
    hintText: hint,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.borderLight),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: const BorderSide(color: AppColors.danger),
    ),
    filled: true,
    fillColor: Colors.white,
  );
}

// ═══════════════════════════════════════════════════════════════════════════
//  WIDGETS COMMUNS POUR LES SHEETS
// ═══════════════════════════════════════════════════════════════════════════

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: AppColors.borderLight,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;

  const _SheetTitle({
    required this.icon,
    required this.color,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel(this.label);

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _SubmitButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _SubmitButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  SÉLECTEUR DE GRAVITÉ
// ═══════════════════════════════════════════════════════════════════════════

class _GraviteSelector extends StatelessWidget {
  final String selected;
  final void Function(String) onChanged;

  const _GraviteSelector({required this.selected, required this.onChanged});

  static const _colors = {
    'legere': AppColors.success,
    'moderee': AppColors.warning,
    'severe': Colors.orange,
    'anaphylactique': AppColors.danger,
  };

  static const _labels = {
    'legere': 'Légère',
    'moderee': 'Modérée',
    'severe': 'Sévère',
    'anaphylactique': '⚠ Anaphylactique',
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: AllergieModel.gravites.map((g) {
        final color = _colors[g] ?? AppColors.textSecondary;
        final label = _labels[g] ?? g;
        final sel = selected == g;
        return GestureDetector(
          onTap: () => onChanged(g),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: sel ? color : color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: color.withValues(alpha: sel ? 1 : 0.3)),
            ),
            child: Text(
              label,
              style: TextStyle(
                color: sel ? Colors.white : color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
