import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../data/models/profil_medical_model.dart';
import '../bloc/profil_medical_bloc.dart';
import '../bloc/profil_medical_event.dart';

class MedicamentSheet extends StatefulWidget {
  final String profilId;
  final MedicamentModel? medicament;

  const MedicamentSheet({super.key, required this.profilId, this.medicament});

  @override
  State<MedicamentSheet> createState() => _MedicamentSheetState();
}

// Couleur pour les médicaments (on utilise primaryLight comme couleur "info")
const Color _medicamentColor = AppColors.primaryLight;

class _MedicamentSheetState extends State<MedicamentSheet> {
  final _formKey = GlobalKey<FormState>();

  final _nomCtrl = TextEditingController();
  final _dosageCtrl = TextEditingController();
  final _frequenceCtrl = TextEditingController();
  final _prescripteurCtrl = TextEditingController();
  final _indicationCtrl = TextEditingController();
  final _effetsSecondairesCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _codeAtcCtrl = TextEditingController();

  String _voieAdmin = 'orale';
  bool _actif = true;
  bool _estSansOrdonnance = false;
  DateTime? _dateDebut;
  DateTime? _dateFin;

  bool get _isEdit => widget.medicament != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medicament;
    if (m != null) {
      _nomCtrl.text = m.nom;
      _dosageCtrl.text = m.dosage ?? '';
      _frequenceCtrl.text = m.frequence ?? '';
      _prescripteurCtrl.text = m.prescripteur ?? '';
      _indicationCtrl.text = m.indication ?? '';
      _effetsSecondairesCtrl.text = m.effetsSecondaires ?? '';
      _notesCtrl.text = m.notes ?? '';
      _codeAtcCtrl.text = m.codeAtc ?? '';
      _voieAdmin = m.voieAdministration ?? 'orale';
      _actif = m.actif;
      _estSansOrdonnance = m.estSansOrdonnance;
      _dateDebut = m.dateDebut;
      _dateFin = m.dateFin;
    }
  }

  @override
  void dispose() {
    _nomCtrl.dispose();
    _dosageCtrl.dispose();
    _frequenceCtrl.dispose();
    _prescripteurCtrl.dispose();
    _indicationCtrl.dispose();
    _effetsSecondairesCtrl.dispose();
    _notesCtrl.dispose();
    _codeAtcCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final medicament = MedicamentModel(
      id: widget.medicament?.id,
      profilMedicalId: widget.profilId,
      nom: _nomCtrl.text.trim(),
      dosage: _dosageCtrl.text.trim().isEmpty ? null : _dosageCtrl.text.trim(),
      frequence: _frequenceCtrl.text.trim().isEmpty
          ? null
          : _frequenceCtrl.text.trim(),
      voieAdministration: _voieAdmin,
      dateDebut: _dateDebut,
      dateFin: _dateFin,
      actif: _actif,
      prescripteur: _prescripteurCtrl.text.trim().isEmpty
          ? null
          : _prescripteurCtrl.text.trim(),
      indication: _indicationCtrl.text.trim().isEmpty
          ? null
          : _indicationCtrl.text.trim(),
      effetsSecondaires: _effetsSecondairesCtrl.text.trim().isEmpty
          ? null
          : _effetsSecondairesCtrl.text.trim(),
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      codeAtc: _codeAtcCtrl.text.trim().isEmpty
          ? null
          : _codeAtcCtrl.text.trim(),
      estSansOrdonnance: _estSansOrdonnance,
    );

    if (_isEdit) {
      context.read<ProfilMedicalBloc>().add(
        UpdateMedicament(profilId: widget.profilId, medicament: medicament),
      );
    } else {
      context.read<ProfilMedicalBloc>().add(
        AddMedicament(profilId: widget.profilId, medicament: medicament),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _pickDateDebut() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateDebut ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Date de début',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _medicamentColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateDebut = picked);
  }

  Future<void> _pickDateFin() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateFin ?? DateTime.now(),
      firstDate: _dateDebut ?? DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: 'Date de fin',
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: _medicamentColor),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _dateFin = picked);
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
                icon: Icons.medication_outlined,
                color: _medicamentColor,
                title: _isEdit
                    ? 'Modifier le médicament'
                    : 'Ajouter un médicament',
              ),
              const SizedBox(height: 20),

              // Nom (obligatoire)
              TextFormField(
                controller: _nomCtrl,
                textCapitalization: TextCapitalization.sentences,
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Nom obligatoire' : null,
                decoration: _deco(
                  label: 'Nom du médicament *',
                  hint: 'ex: Paracétamol, Amoxicilline…',
                ),
              ),
              const SizedBox(height: 14),

              // Dosage
              TextFormField(
                controller: _dosageCtrl,
                decoration: _deco(label: 'Dosage', hint: 'ex: 500mg, 20ml…'),
              ),
              const SizedBox(height: 14),

              // Fréquence
              TextFormField(
                controller: _frequenceCtrl,
                decoration: _deco(
                  label: 'Fréquence',
                  hint: 'ex: 3 fois par jour, toutes les 8h…',
                ),
              ),
              const SizedBox(height: 14),

              // Voie d'administration
              const _SectionLabel('Voie d\'administration'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                children: MedicamentModel.voies.map((v) {
                  final sel = _voieAdmin == v;
                  return ChoiceChip(
                    label: Text(
                      _voieLabel(v),
                      style: TextStyle(
                        color: sel ? Colors.white : AppColors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                    selected: sel,
                    selectedColor: _medicamentColor,
                    onSelected: (_) => setState(() => _voieAdmin = v),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),

              // Dates
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDateDebut,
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
                              Icons.play_arrow_rounded,
                              color: _medicamentColor,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _dateDebut != null
                                    ? 'Début: ${_dateDebut!.day}/${_dateDebut!.month}/${_dateDebut!.year}'
                                    : 'Date de début',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _dateDebut != null
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      onTap: _pickDateFin,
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
                              Icons.stop_rounded,
                              color: _medicamentColor,
                              size: 16,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _dateFin != null
                                    ? 'Fin: ${_dateFin!.day}/${_dateFin!.month}/${_dateFin!.year}'
                                    : 'Date de fin',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: _dateFin != null
                                      ? AppColors.textPrimary
                                      : AppColors.textTertiary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Prescripteur
              TextFormField(
                controller: _prescripteurCtrl,
                decoration: _deco(label: 'Prescripteur (optionnel)'),
              ),
              const SizedBox(height: 14),

              // Indication
              TextFormField(
                controller: _indicationCtrl,
                maxLines: 2,
                decoration: _deco(
                  label: 'Indication',
                  hint: 'Pourquoi ce médicament est prescrit…',
                ),
              ),
              const SizedBox(height: 14),

              // Effets secondaires
              TextFormField(
                controller: _effetsSecondairesCtrl,
                maxLines: 2,
                decoration: _deco(label: 'Effets secondaires (optionnel)'),
              ),
              const SizedBox(height: 14),

              // Code ATC
              TextFormField(
                controller: _codeAtcCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: _deco(
                  label: 'Code ATC (optionnel)',
                  hint: 'ex: N02BE01',
                ),
              ),
              const SizedBox(height: 14),

              // Switches
              SwitchListTile.adaptive(
                value: _actif,
                onChanged: (v) => setState(() => _actif = v),
                title: const Text(
                  'Traitement en cours',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: AppColors.success,
                activeTrackColor: AppColors.success.withValues(alpha: 0.5),
                contentPadding: EdgeInsets.zero,
              ),
              SwitchListTile.adaptive(
                value: _estSansOrdonnance,
                onChanged: (v) => setState(() => _estSansOrdonnance = v),
                title: const Text(
                  'Médicament sans ordonnance',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                activeThumbColor: _medicamentColor,
                activeTrackColor: _medicamentColor.withValues(alpha: 0.5),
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
                color: _medicamentColor,
                onTap: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _voieLabel(String voie) {
    switch (voie) {
      case 'orale':
        return 'Orale';
      case 'injectable':
        return 'Injectable';
      case 'topique':
        return 'Topique';
      case 'inhalation':
        return 'Inhalation';
      case 'sublinguale':
        return 'Sublinguale';
      case 'rectale':
        return 'Rectale';
      case 'ophtalmique':
        return 'Ophtalmique';
      default:
        return 'Autre';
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
      borderSide: const BorderSide(color: _medicamentColor),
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
