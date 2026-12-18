import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/parametre_vital_repository.dart';
import '../../../parametres_vitaux/data/models/parametre_vital_model.dart';
import 'parametre_vital_event.dart';
import 'parametre_vital_state.dart';

class ParametreVitalBloc
    extends Bloc<ParametreVitalEvent, ParametreVitalState> {
  final ParametreVitalRepository repository;

  ParametreVitalBloc({required this.repository})
    : super(ParametreVitalInitial()) {
    on<LoadHistorique>(_onLoadHistorique);
    on<AjouterMesure>(_onAjouterMesure);
    on<SupprimerMesure>(_onSupprimerMesure);
    on<LoadDashboard>(_onLoadDashboard);
    on<LoadStatistiques>(_onLoadStatistiques);
    on<LoadGraphique>(_onLoadGraphique);
  }

  // ── Handlers ──────────────────────────────────────────────────────────────────

  Future<void> _onLoadHistorique(
    LoadHistorique event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      final historique = await repository.getHistorique(
        event.patientId,
        type: event.type,
        dateDebut: event.dateDebut,
        dateFin: event.dateFin,
        niveauAlerte: event.niveauAlerte,
      );

      // Calcul des tendances réelles
      final tendances = _calculerTendances(historique);

      emit(ParametreVitalLoaded(historique: historique, tendances: tendances));
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  Future<void> _onAjouterMesure(
    AjouterMesure event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      await repository.ajouterMesure(
        // ← suppression de 'final created ='
        event.patientId,
        event.mesure,
      );
      emit(
        const ParametreVitalActionSuccess('Mesure enregistrée avec succès.'),
      );

      // Recharger l'historique après ajout
      add(LoadHistorique(event.patientId, type: event.mesure.type));
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  Future<void> _onSupprimerMesure(
    SupprimerMesure event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      await repository.supprimerMesure(event.mesureId);
      emit(const ParametreVitalActionSuccess('Mesure supprimée avec succès.'));

      // Recharger l'historique si on connaît le patientId
      if (state is ParametreVitalLoaded) {
        final current = state as ParametreVitalLoaded;
        if (current.historique.isNotEmpty) {
          add(LoadHistorique(current.historique.first.patientId));
        }
      }
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  Future<void> _onLoadDashboard(
    LoadDashboard event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      final dashboard = await repository.getDashboard(event.patientId);
      emit(ParametreVitalDashboardLoaded(dashboard));
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  Future<void> _onLoadStatistiques(
    LoadStatistiques event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      final stats = await repository.getStatistiques(
        event.patientId,
        event.type,
        dateDebut: event.dateDebut,
        dateFin: event.dateFin,
      );
      emit(ParametreVitalStatistiquesLoaded(stats));
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  Future<void> _onLoadGraphique(
    LoadGraphique event,
    Emitter<ParametreVitalState> emit,
  ) async {
    emit(ParametreVitalLoading());
    try {
      final graphique = await repository.getDonneesGraphique(
        event.patientId,
        event.type,
        dateDebut: event.dateDebut,
        dateFin: event.dateFin,
      );
      emit(ParametreVitalGraphiqueLoaded(graphique));
    } catch (e) {
      emit(ParametreVitalError(_msg(e)));
    }
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  Map<String, dynamic> _calculerTendances(
    List<ParametreVitalModel> historique,
  ) {
    if (historique.length < 2) {
      return {'isStable': true, 'tendance': 'insuffisant', 'variation': 0.0};
    }

    // Calcul de la tendance sur les N dernières mesures
    final recent = historique.take(10).toList();
    final valeurs = recent.map((m) => m.valeurPrimaire).toList();
    final moyenne = valeurs.reduce((a, b) => a + b) / valeurs.length;
    final premiere = valeurs.first;
    final derniere = valeurs.last;
    final variation = derniere - premiere;
    final seuil = moyenne * 0.1; // 10% de variation significative

    return {
      'isStable': variation.abs() < seuil,
      'tendance': variation.abs() < seuil
          ? 'stable'
          : variation > 0
          ? 'hausse'
          : 'baisse',
      'variation': variation,
      'moyenne': moyenne,
    };
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '').trim();
}
