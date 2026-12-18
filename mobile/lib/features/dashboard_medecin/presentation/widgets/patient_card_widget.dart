import 'package:flutter/material.dart';

class PatientCardWidget extends StatelessWidget {
  final String nomComplet;
  final int nbAlertesActives;
  final String statutSurveillance;
  final VoidCallback onTap;

  const PatientCardWidget({
    super.key,
    required this.nomComplet,
    required this.nbAlertesActives,
    required this.statutSurveillance,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: nbAlertesActives > 0 ? Colors.red : Colors.green,
          child: const Icon(Icons.person, color: Colors.white),
        ),
        title: Text(nomComplet),
        subtitle: Text('Statut: $statutSurveillance'),
        trailing: nbAlertesActives > 0
            ? Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$nbAlertesActives',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}
