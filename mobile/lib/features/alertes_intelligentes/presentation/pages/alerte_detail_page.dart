import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/models/alerte_model.dart';
import '../bloc/alerte_action_bloc.dart';
import '../bloc/alerte_action_event.dart';
import '../bloc/alerte_action_state.dart';
import '../widgets/alerte_action_dialog.dart';
import '../../../../core/constants/app_colors.dart';

class AlerteDetailPage extends StatelessWidget {
  final AlerteModel alerte;

  const AlerteDetailPage({super.key, required this.alerte});

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }

  void _showActionDialog(
    BuildContext context,
    String title,
    String actionLabel,
    Function(String) onConfirm,
  ) async {
    final result = await showDialog<String>(
      context: context,
      builder: (_) =>
          AlerteActionDialog(title: title, actionLabel: actionLabel),
    );

    if (result != null) {
      onConfirm(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AlerteActionBloc, AlerteActionState>(
      listener: (context, state) {
        if (state is AlerteActionLoading) {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (_) => const Center(child: CircularProgressIndicator()),
          );
        } else if (state is AlerteActionSuccess) {
          Navigator.of(context).pop(); // Close loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.of(context).pop(true); // Return true to trigger refresh
        } else if (state is AlerteActionError) {
          Navigator.of(context).pop(); // Close loading
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.message), backgroundColor: Colors.red),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Détails de l\'alerte'),
          backgroundColor: AppColors.primary,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionTitle('Informations générales'),
              _buildInfoRow('Patient', alerte.patientNom),
              _buildInfoRow('Constante', alerte.constante),
              _buildInfoRow('Valeur mesurée', alerte.valeur.toString()),
              _buildInfoRow('Date', _formatDate(alerte.dateCreation)),
              const SizedBox(height: 16),
              _buildSectionTitle('Criticité & Statut'),
              _buildInfoBadge(
                'Niveau',
                alerte.niveau.value.toUpperCase(),
                alerte.niveau.color,
              ),
              const SizedBox(height: 8),
              _buildInfoBadge(
                'Statut',
                alerte.statut.value.toUpperCase(),
                Colors.grey,
              ),
              const SizedBox(height: 16),
              _buildSectionTitle('Message'),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Text(alerte.message),
              ),
              if (alerte.notes != null && alerte.notes!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildSectionTitle('Notes / Raison'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(alerte.notes!),
                ),
              ],
              const SizedBox(height: 32),
              if (alerte.transitionsAutorisees.isNotEmpty)
                _buildSectionTitle('Actions disponibles'),
              if (alerte.transitionsAutorisees.contains('acquitter'))
                _buildActionButton(
                  context,
                  'Acquitter l\'alerte',
                  Icons.check_circle_outline,
                  Colors.blue,
                  () {
                    context.read<AlerteActionBloc>().add(
                      AcquitterAlerteEvent(alerte.id),
                    );
                  },
                ),
              if (alerte.transitionsAutorisees.contains('resoudre'))
                _buildActionButton(
                  context,
                  'Résoudre l\'alerte',
                  Icons.done_all,
                  Colors.green,
                  () {
                    _showActionDialog(
                      context,
                      'Résoudre l\'alerte',
                      'Résoudre',
                      (note) {
                        context.read<AlerteActionBloc>().add(
                          ResoudreAlerteEvent(alerte.id, note),
                        );
                      },
                    );
                  },
                ),
              if (alerte.transitionsAutorisees.contains('faux_positif'))
                _buildActionButton(
                  context,
                  'Signaler Faux Positif',
                  Icons.error_outline,
                  Colors.orange,
                  () {
                    _showActionDialog(
                      context,
                      'Signaler Faux Positif',
                      'Signaler',
                      (raison) {
                        context.read<AlerteActionBloc>().add(
                          SignalerFauxPositifEvent(alerte.id, raison),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0, top: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              '$label:',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBadge(String label, String value, Color color) {
    return Row(
      children: [
        SizedBox(
          width: 120,
          child: Text(
            '$label:',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: Colors.grey,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color),
          ),
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onPressed,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: color,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: Icon(icon, color: Colors.white),
          label: Text(
            label,
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          onPressed: onPressed,
        ),
      ),
    );
  }
}
