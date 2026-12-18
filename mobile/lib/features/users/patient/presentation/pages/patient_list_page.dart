import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/patient_bloc.dart';
import '../bloc/patient_event.dart';
import '../bloc/patient_state.dart';
import '../../data/models/patient_model.dart';
import '../../data/repositories/patient_repository.dart';
import '../widgets/patient_card.dart';

const _kPrimary = Color(0xFF2D9CDB);
const _kSuccess = Color(0xFF27AE60);
const _kDanger = Color(0xFFEF4444);
const _kTextPrimary = Color(0xFF1F2937);
const _kBackground = Color(0xFFF8FAFC);
const _kBorderColor = Color(0xFFE5E7EB);

class PatientListPage extends StatelessWidget {
  const PatientListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          PatientBloc(repository: PatientRepository())
            ..add(const LoadPatients()),
      child: const _PatientListView(),
    );
  }
}

class _PatientListView extends StatefulWidget {
  const _PatientListView();

  @override
  State<_PatientListView> createState() => _PatientListViewState();
}

class _PatientListViewState extends State<_PatientListView> {
  final _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  @override
  void dispose() {
    _searchCtrl.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  void _onSearch(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 500), () {
      context.read<PatientBloc>().add(SearchPatients(query));
    });
  }

  void _onDelete(PatientModel patient) {
    showDialog(
      context: context,
      builder: (_) => DeletePatientDialog(
        patient: patient,
        onConfirm: () =>
            context.read<PatientBloc>().add(DeletePatient(patient.id)),
      ),
    );
  }

  void _onToggleStatut(PatientModel patient) {
    showDialog(
      context: context,
      builder: (_) => ToggleStatutPatientDialog(
        patient: patient,
        onConfirm: () => context.read<PatientBloc>().add(
          ToggleStatutPatient(patient.id, !patient.estActif),
        ),
      ),
    );
  }

  void _onAffecter(PatientModel patient) {
    final TextEditingController familleIdCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Affecter ${patient.nomComplet} à une famille'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Veuillez entrer l\'ID de la famille à laquelle vous souhaitez lier ce patient :',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: familleIdCtrl,
              decoration: const InputDecoration(
                labelText: 'ID Famille',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (familleIdCtrl.text.isNotEmpty) {
                context.read<PatientBloc>().add(
                  AffecterPatientFamille(
                    idPatient: patient.id,
                    idFamille: familleIdCtrl.text,
                  ),
                );
                Navigator.pop(ctx);
              }
            },
            child: const Text('Affecter'),
          ),
        ],
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: _kSuccess,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: _kDanger,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PatientBloc, PatientState>(
      listener: (context, state) {
        if (state is PatientDeleted) {
          _showSuccess('Le patient a été supprimé avec succès.');
          context.read<PatientBloc>().add(const LoadPatients());
        } else if (state is PatientStatutChanged) {
          final action = state.patient.estActif ? 'activé' : 'désactivé';
          _showSuccess(
            'Le compte de ${state.patient.nomComplet} a été $action.',
          );
          context.read<PatientBloc>().add(const LoadPatients());
        } else if (state is PatientAffecteSuccess) {
          _showSuccess('Le patient a été affecté à la famille avec succès.');
          context.read<PatientBloc>().add(const LoadPatients());
        } else if (state is PatientError) {
          _showError(state.message);
          context.read<PatientBloc>().add(const LoadPatients());
        }
      },
      child: Scaffold(
        backgroundColor: _kBackground,
        body: Column(
          children: [
            _Header(),
            _SearchBar(controller: _searchCtrl, onChanged: _onSearch),
            Expanded(
              child: BlocBuilder<PatientBloc, PatientState>(
                builder: (context, state) {
                  if (state is PatientLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  List<PatientModel> patients = [];
                  if (state is PatientsLoaded) {
                    patients = state.patients;
                  } else if (state is PatientActionLoading) {
                    patients = state.currentPatients;
                  }

                  if (patients.isEmpty) {
                    return const Center(child: Text('Aucun patient trouvé.'));
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    itemCount: patients.length,
                    itemBuilder: (ctx, i) => PatientCard(
                      patient: patients[i],
                      onEdit: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Fonctionnalité en cours de développement',
                            ),
                          ),
                        );
                      },
                      onDelete: () => _onDelete(patients[i]),
                      onToggleStatut: () => _onToggleStatut(patients[i]),
                      onViewDetail: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Fonctionnalité en cours de développement',
                            ),
                          ),
                        );
                      },
                      onAffecter: () => _onAffecter(patients[i]),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _kPrimary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(Icons.people_outline, color: _kPrimary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gestion des Patients',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _kTextPrimary,
                  ),
                ),
                BlocBuilder<PatientBloc, PatientState>(
                  builder: (context, state) {
                    int count = 0;
                    if (state is PatientsLoaded) count = state.patients.length;
                    if (state is PatientActionLoading) {
                      count = state.currentPatients.length;
                    }
                    return Text(
                      '$count patient${count > 1 ? 's' : ''} enregistré${count > 1 ? 's' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF6B7280),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final void Function(String) onChanged;

  const _SearchBar({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: _kTextPrimary),
        decoration: InputDecoration(
          hintText: 'Rechercher par nom, email…',
          hintStyle: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: Color(0xFF9CA3AF),
          ),
          suffixIcon: controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: Color(0xFF9CA3AF),
                  ),
                  onPressed: () {
                    controller.clear();
                    onChanged('');
                  },
                )
              : null,
          filled: true,
          fillColor: _kBackground,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kBorderColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kBorderColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: _kPrimary, width: 1.5),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 12,
          ),
        ),
      ),
    );
  }
}
