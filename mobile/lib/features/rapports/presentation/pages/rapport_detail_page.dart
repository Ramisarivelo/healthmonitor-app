import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/rapport_model.dart';
import '../bloc/rapport_bloc.dart';
import '../bloc/rapport_event.dart';
import '../bloc/rapport_state.dart';

class RapportDetailPage extends StatefulWidget {
  final String patientId;
  final int mois;
  final int annee;

  const RapportDetailPage({
    super.key,
    required this.patientId,
    required this.mois,
    required this.annee,
  });

  @override
  State<RapportDetailPage> createState() => _RapportDetailPageState();
}

class _RapportDetailPageState extends State<RapportDetailPage> {
  @override
  void initState() {
    super.initState();
    // Dispatch event to fetch rapport details
    context.read<RapportBloc>().add(
      GetRapportPatientEvent(
        patientId: widget.patientId,
        mois: widget.mois,
        annee: widget.annee,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Détails du Rapport - ${widget.mois}/${widget.annee}'),
        backgroundColor: Colors.teal[700],
      ),
      body: BlocBuilder<RapportBloc, RapportState>(
        builder: (context, state) {
          if (state is RapportLoading) {
            return const Center(child: CircularProgressIndicator());
          } else if (state is RapportError) {
            return Center(
              child: Text(
                'Erreur: ${state.message}',
                style: const TextStyle(color: Colors.red),
              ),
            );
          } else if (state is RapportMensuelLoaded) {
            final rapport = state.rapport;
            return _buildRapportDetails(rapport);
          }
          return const Center(child: Text('Aucune donnée disponible.'));
        },
      ),
    );
  }

  Widget _buildRapportDetails(RapportMensuelModel rapport) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistiques des paramètres vitaux',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          if (rapport.statistiques.isEmpty)
            const Text('Aucune statistique disponible.'),
          ...rapport.statistiques.entries.map((entry) {
            final stats = entry.value as Map<String, dynamic>;
            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      stats['libelle'] ?? entry.key,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: Colors.teal,
                      ),
                    ),
                    const Divider(),
                    const SizedBox(height: 8),
                    _buildStatRow(
                      'Nombre de mesures',
                      '${stats['nb_mesures'] ?? 0}',
                    ),
                    _buildStatRow(
                      'Moyenne',
                      '${stats['moyenne'] ?? '-'} ${stats['unite'] ?? ''}',
                    ),
                    _buildStatRow(
                      'Min',
                      '${stats['min'] ?? '-'} ${stats['unite'] ?? ''}',
                    ),
                    _buildStatRow(
                      'Max',
                      '${stats['max'] ?? '-'} ${stats['unite'] ?? ''}',
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
