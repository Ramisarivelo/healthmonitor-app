import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../bloc/parametre_vital_bloc.dart';
import '../bloc/parametre_vital_event.dart';
import '../bloc/parametre_vital_state.dart';

class ParametresVitauxPage extends StatefulWidget {
  final String patientId;

  const ParametresVitauxPage({super.key, required this.patientId});

  @override
  State<ParametresVitauxPage> createState() => _ParametresVitauxPageState();
}

class _ParametresVitauxPageState extends State<ParametresVitauxPage> {
  @override
  void initState() {
    super.initState();
    context.read<ParametreVitalBloc>().add(LoadHistorique(widget.patientId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres Vitaux'),
        backgroundColor: AppColors.primary,
        actions: [
          // CORRECTION : Bouton de synchronisation supprimé
          // La fonctionnalité sera implémentée via une vraie intégration Bluetooth
          // plus tard. En attendant, le bouton est retiré.
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () {
              Navigator.pushNamed(
                context,
                '/ajouter-parametre-vital',
                arguments: widget.patientId,
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<ParametreVitalBloc, ParametreVitalState>(
        listener: (context, state) {
          if (state is ParametreVitalActionSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.success,
              ),
            );
          } else if (state is ParametreVitalError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppColors.danger,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is ParametreVitalLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is ParametreVitalLoaded) {
            final vitaux = state.historique;
            if (vitaux.isEmpty) {
              return const Center(
                child: Text("Aucun paramètre vital enregistré."),
              );
            }

            return Column(
              children: [
                // Tendance
                if (state.tendances.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Card(
                      color: AppColors.primaryContainer,
                      child: ListTile(
                        leading: const Icon(
                          Icons.trending_up,
                          color: AppColors.primaryDark,
                        ),
                        title: const Text('Tendance'),
                        subtitle: Text(
                          state.tendances['isStable'] == true
                              ? 'Stable'
                              : 'Fluctuant',
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    itemCount: vitaux.length,
                    itemBuilder: (context, index) {
                      final v = vitaux[index];
                      Color niveauColor = AppColors.normalVital;
                      if (v.niveauAlerte == 'warning') {
                        niveauColor = AppColors.warningVital;
                      }
                      if (v.niveauAlerte == 'urgent') {
                        niveauColor = AppColors.urgenceVital;
                      }

                      return Card(
                        margin: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: niveauColor.withValues(alpha: 0.2),
                            child: Icon(Icons.favorite, color: niveauColor),
                          ),
                          title: Text(
                            '${v.type} - ${v.valeurPrimaire} ${v.unite}',
                          ),
                          subtitle: Text(
                            'Source: ${v.source}\n${v.mesureA.toString().substring(0, 16)}',
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}
