import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';
import '../bloc/profil_medical_bloc.dart';
import '../bloc/profil_medical_event.dart';

class MaladieSheet extends StatefulWidget {
  final String profilId;
  final MaladieChronique? maladie;

  const MaladieSheet({super.key, required this.profilId, this.maladie});

  @override
  State<MaladieSheet> createState() => _MaladieSheetState();
}

class _MaladieSheetState extends State<MaladieSheet> {
  final _formKey = GlobalKey<FormState>();

  final _nomCtrl = TextEditingController();
  final _codeCim10Ctrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _medecinCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _severite = 'legere';
  bool _actif = true;
  bool _sousControle = false;
  DateTime? _dateDiagnostic;

  bool get _isEdit => widget.maladie != null;

  @override
  void initState() {
    super.initState();
    final m = widget.maladie;
    if (m != null) {
      _nomCtrl.text = m.nom;
      _codeCim10Ctrl.text = m.codeCim10 ?? '';
      _descriptionCtrl.text = m.description ?? '';
      _medecinCtrl.text = m.medecinDiagnostiqueur ?? '';
      _notesCtrl.text = m.notes ?? '';
      _severite = m.severite;
      _actif = m.actif;
      _sousControle = m.sousControle;
      _dateDiagnostic = m.dateDiagnostic;
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _codeCim10Ctrl.dispose();
    _descriptionCtrl.dispose();
    _medecinCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final maladie = MaladieChronique(
      id: widget.maladie?.id,
      profilMedicalId: widget.profilId,
      nom: _nomCtrl.text.trim(),
      codeCim10: _codeCim10Ctrl.text.trim().isEmpty
          ? null
          : _codeCim10Ctrl.text.trim(),
      description: _descriptionCtrl.text.trim().isEmpty
          ? null
          : _descriptionCtrl.text.trim(),
      dateDiagnostic: _dateDiagnostic,
      actif: _actif,
      medecinDiagnostiqueur: _medecinCtrl.text.trim().isEmpty
          ? null
          : _medecinCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      severite: _severite,
      sousControle: _sousControle,
    );

    if (_isEdit) {
      context.read<ProfilMedicalBloc>().add(
        UpdateMaladie(profilId: widget.profilId, maladie: maladie),
      );
    } else {
      context.read<ProfilMedicalBloc>().add(
        AddMaladie(profilId: widget.profilId, maladie: maladie),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateDiagnostic ?? DateTime.now(),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      helpText: 'Date du diagnostic',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateDiagnostic = picked);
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
                icon: Icons.favorite_outlined,
                color: AppColors.primary,
                title: _isEdit ? 'Modifier la maladie' : 'Ajouter une maladie',
              ),
              const SizedBox(height: 20),

              // Nom (obligatoire)
              TextFormField(
                controller: _nomCtrl,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nom obligatoire' : null,
                decoration: _deco(
                  label: 'Nom de la maladie *',
                  hint: 'ex: Diabète de type 2, Hypertension…',
                ),
              ),
              const SizedBox(height: 14),

              // Code CIM-10
              TextFormField(
                controller: _codeCim10Ctrl,
                textCapitalization: TextCapitalization.characters,
                decoration: _deco(
                  label: 'Code CIM-10 (optionnel)',
                  hint: 'ex: E11, I10…',
                ),
              ),
              const SizedBox(height: 14),

              // Sévérité
              const _SectionLabel('Sévérité'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: MaladieChronique.severites.map((s) {
                  final m = MaladieChronique(nom: '', severite: s);
                  final sel = _severite == s;
                  final color = _severiteColor(s);
                  return ChoiceChip(
                    label: Text(
                      m.severiteLabel,
                      style: TextStyle(
                        color: sel ? Colors.white : color,
                        fontSize: 12,
                      ),
                    ),
                    selected: sel,
                    selectedColor: color,
                    onSelected: (_) => setState(() => _severite = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Description
              TextFormField(
                controller: _descriptionCtrl,
                maxLines: 2,
                decoration: _deco(
                  label: 'Description',
                  hint: 'Détails sur la maladie…',
                ),
              ),
              const SizedBox(height: 14),

              // Date de diagnostic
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
                        color: AppColors.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _dateDiagnostic != null
                            ? 'Diagnostic le ${_dateDiagnostic!.day}/${_dateDiagnostic!.month}/${_dateDiagnostic!.year}'
                            : 'Date du diagnostic (optionnel)',
                        style: TextStyle(
                          fontSize: 13,
                          color: _dateDiagnostic != null
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Médecin diagnostiqueur
              TextFormField(
                controller: _medecinCtrl,
                decoration: _deco(label: 'Médecin diagnostiqueur (optionnel)'),
              ),
              const SizedBox(height: 14),

              // Switches
              SwitchListTile.adaptive(
                value: _actif,
                onChanged: (v) => setState(() => _actif = v),
                title: const Text(
                  'Maladie active',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.success,
                activeTrackColor: AppColors.success.withValues(alpha: 0.5),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile.adaptive(
                value: _sousControle,
                onChanged: (v) => setState(() => _sousControle = v),
                title: const Text(
                  'Sous contrôle médical',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.primary,
                activeTrackColor: AppColors.primary.withValues(alpha: 0.5),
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
                color: AppColors.primary,
                onTap: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _severiteColor(String severite) {
    switch (severite) {
      case 'legere':
        return AppColors.success;
      case 'moderee':
        return AppColors.warning;
      case 'severe':
        return Colors.orange;
      case 'critique':
        return AppColors.danger;
      default:
        return AppColors.textSecondary;
    }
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
      borderSide: const BorderSide(color: AppColors.primary),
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
