import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../injection_container.dart';
import '../../domain/entities/recommandation_entity.dart';
import '../../../dashboard_medecin/data/models/dashboard_medecin_models.dart';
import '../../../dashboard_medecin/data/repositories/dashboard_medecin_repository.dart';
import '../bloc/recommandation_bloc.dart';
import '../bloc/recommandation_event.dart';
import '../bloc/recommandation_state.dart';

class RecommandationFormPage extends StatefulWidget {
  final RecommandationEntity? recommandation;
  final bool isMedecin;

  const RecommandationFormPage({
    super.key,
    this.recommandation,
    this.isMedecin = true,
  });

  @override
  State<RecommandationFormPage> createState() => _RecommandationFormPageState();
}

class _RecommandationFormPageState extends State<RecommandationFormPage> {
  final _formKey = GlobalKey<FormState>();

  final _titreController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _notesController = TextEditingController();

  String? _selectedPatientId;
  String _selectedType = RecommandationTypes.autre;
  String _selectedPriorite = RecommandationPriorites.normale;

  DateTime? _dateRecommandation;
  DateTime? _dateEcheance;

  // Liste des patients (pour le médecin)
  List<PatientResumeMedecin> _patients = [];
  bool _loadingPatients = false;

  bool get _isEdit => widget.recommandation != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      final r = widget.recommandation!;
      _titreController.text = r.titre;
      _descriptionController.text = r.description;
      _notesController.text = r.notes ?? '';
      _selectedType = r.type;
      _selectedPriorite = r.priorite;
      _selectedPatientId = r.patientId;
      _dateRecommandation = r.dateRecommandation;
      _dateEcheance = r.dateEcheance;
    }

    if (widget.isMedecin) {
      _loadPatients();
    }
  }

  @override
  void dispose() {
    _titreController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _loadPatients() async {
    setState(() => _loadingPatients = true);
    try {
      final repo = sl<DashboardMedecinRepository>();
      _patients = await repo.fetchPatients();
    } catch (e) {
      _patients = [];
    } finally {
      if (mounted) setState(() => _loadingPatients = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    if (_isEdit) {
      context.read<RecommandationBloc>().add(
        UpdateRecommandation(
          id: widget.recommandation!.id,
          titre: _titreController.text.trim(),
          description: _descriptionController.text.trim(),
          type: _selectedType,
          priorite: _selectedPriorite,
          dateRecommandation: _dateRecommandation,
          dateEcheance: _dateEcheance,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        ),
      );
    } else {
      context.read<RecommandationBloc>().add(
        CreateRecommandation(
          patientId: _selectedPatientId ?? '',
          titre: _titreController.text.trim(),
          description: _descriptionController.text.trim(),
          type: _selectedType,
          priorite: _selectedPriorite,
          dateRecommandation: _dateRecommandation,
          dateEcheance: _dateEcheance,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        ),
      );
    }

    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text(
          _isEdit ? 'Modifier la recommandation' : 'Nouvelle recommandation',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Annuler',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          TextButton(
            onPressed: _submit,
            child: Text(
              _isEdit ? 'Enregistrer' : 'Créer',
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      body: BlocConsumer<RecommandationBloc, RecommandationState>(
        listener: (context, state) {
          if (state is RecommandationActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
                behavior: SnackBarBehavior.floating,
              ),
            );
            Navigator.pop(context, true);
          } else if (state is RecommandationError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        },
        builder: (context, state) {
          final isLoading = state is RecommandationLoading;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (widget.isMedecin && !_isEdit) _buildPatientSelector(),
                  TextFormField(
                    controller: _titreController,
                    readOnly: isLoading,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'Le titre est requis'
                        : null,
                    decoration: _deco(
                      label: 'Titre *',
                      hint: 'Ex: Vérifier la tension',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _descriptionController,
                    readOnly: isLoading,
                    maxLines: 4,
                    validator: (v) => v == null || v.trim().isEmpty
                        ? 'La description est requise'
                        : null,
                    decoration: _deco(
                      label: 'Description *',
                      hint: 'Détaillez la recommandation…',
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedType,
                    validator: (v) => v == null ? 'Sélectionnez un type' : null,
                    items: RecommandationTypes.values.map((t) {
                      return DropdownMenuItem(
                        value: t,
                        child: Text(RecommandationTypes.label(t)),
                      );
                    }).toList(),
                    onChanged: !isLoading
                        ? (v) => setState(() => _selectedType = v!)
                        : null,
                    decoration: _deco(label: 'Type'),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedPriorite,
                    validator: (v) =>
                        v == null ? 'Sélectionnez une priorité' : null,
                    items: RecommandationPriorites.values.map((p) {
                      return DropdownMenuItem(
                        value: p,
                        child: Text(RecommandationPriorites.label(p)),
                      );
                    }).toList(),
                    onChanged: !isLoading
                        ? (v) => setState(() => _selectedPriorite = v!)
                        : null,
                    decoration: _deco(label: 'Priorité'),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _DatePickerField(
                          label: 'Date de recommandation',
                          value: _dateRecommandation,
                          onChanged: (d) =>
                              setState(() => _dateRecommandation = d),
                          enabled: !isLoading,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _DatePickerField(
                          label: 'Date d\'échéance',
                          value: _dateEcheance,
                          onChanged: (d) => setState(() => _dateEcheance = d),
                          enabled: !isLoading,
                          firstDate: _dateRecommandation ?? DateTime.now(),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _notesController,
                    readOnly: isLoading,
                    maxLines: 3,
                    decoration: _deco(label: 'Notes (optionnel)'),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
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
                          : Text(
                              _isEdit
                                  ? 'Enregistrer'
                                  : 'Créer la recommandation',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Patient Selector ─────────────────────────────────────────────────────────

  Widget _buildPatientSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Patient *',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedPatientId,
          hint: const Text('Sélectionner un patient'),
          isExpanded: true,
          items: _patients.map((p) {
            return DropdownMenuItem(
              value: p.id,
              child: Text(p.nomComplet, overflow: TextOverflow.ellipsis),
            );
          }).toList(),
          onChanged: _loadingPatients
              ? null
              : (v) => setState(() => _selectedPatientId = v),
          validator: (v) =>
              v == null ? 'Veuillez sélectionner un patient' : null,
          decoration: InputDecoration(
            hintText: _loadingPatients ? 'Chargement des patients...' : null,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            enabledBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: AppColors.borderLight),
            ),
            focusedBorder: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(12)),
              borderSide: BorderSide(color: AppColors.primary),
            ),
            filled: true,
            fillColor: Colors.white,
            suffixIcon: _loadingPatients
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: Padding(
                      padding: EdgeInsets.all(8.0),
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  InputDecoration _deco({String? label, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.borderLight),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.primary),
      ),
      errorBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
        borderSide: BorderSide(color: AppColors.danger),
      ),
      filled: true,
      fillColor: Colors.white,
    );
  }
}

// ── Date Picker Field ─────────────────────────────────────────────────────────

class _DatePickerField extends StatelessWidget {
  final String label;
  final DateTime? value;
  final void Function(DateTime?) onChanged;
  final bool enabled;
  final DateTime? firstDate;

  const _DatePickerField({
    required this.label,
    required this.value,
    required this.onChanged,
    this.enabled = true,
    this.firstDate,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled
          ? () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: value ?? DateTime.now(),
                firstDate: firstDate ?? DateTime(2020),
                lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
              );
              if (picked != null) onChanged(picked);
            }
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: enabled ? Colors.white : AppColors.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: enabled ? AppColors.borderLight : AppColors.borderLight,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: enabled ? AppColors.primary : AppColors.textTertiary,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                value != null
                    ? '${value!.day.toString().padLeft(2, '0')}/'
                          '${value!.month.toString().padLeft(2, '0')}/'
                          '${value!.year}'
                    : label,
                style: TextStyle(
                  color: value != null
                      ? AppColors.textPrimary
                      : AppColors.textTertiary,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
