import 'package:flutter/material.dart';
import '../../data/models/lien_famille_model.dart';

class PatientSummaryWidget extends StatelessWidget {
  final LienFamilleModel patient;

  const PatientSummaryWidget({super.key, required this.patient});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Colors.teal,
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(
          'Patient ID: ${patient.patientId}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Lien: ${patient.lienParente} | Statut: ${patient.statut}',
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          size: 16,
          color: Colors.teal,
        ),
        onTap: () {
          // Navigation vers les détails du patient
        },
      ),
    );
  }
}
