// mobile_flutter/lib/features/notifications/presentation/bloc/notification_bloc.dart
//
// =============================================================================
// CORRECTION APPLIQUÉE :
//
// F-01 [CRITIQUE] — argument_type_not_assignable (ligne ~79)
//   ERREUR  : "The argument type 'int' can't be assigned to the parameter
//              type 'String?'."
//   CAUSE   : Le code précédent passait `id: 0` (int) alors que
//             ConfigurationNotification.id est de type String?
//   FIX     : Supprimer le paramètre `id` (il est nullable, default null).
//             L'id est géré côté serveur et ne doit pas être envoyé lors
//             d'une mise à jour de configuration.
// =============================================================================

import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/notification_repository.dart';
import '../../data/models/notification_model.dart';
import 'notification_event.dart';
import 'notification_state.dart';

class NotificationBloc extends Bloc<NotificationEvent, NotificationState> {
  final NotificationRepository repository;

  NotificationBloc({required this.repository}) : super(NotificationInitial()) {
    on<LoadHistorique>(_onLoadHistorique);
    on<MarquerNotificationLue>(_onMarquerNotificationLue);
    on<MarquerToutesLues>(_onMarquerToutesLues);
    on<LoadConfiguration>(_onLoadConfiguration);
    on<UpdateConfiguration>(_onUpdateConfiguration);
    on<TestCanal>(_onTestCanal);
  }

  Future<void> _onLoadHistorique(
    LoadHistorique event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      final historiques = await repository.getHistorique(event.utilisateurId);
      emit(HistoriqueLoaded(historiques));
    } catch (e) {
      emit(NotificationError(_msg(e)));
    }
  }

  Future<void> _onMarquerNotificationLue(
    MarquerNotificationLue event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      await repository.marquerLue(event.utilisateurId, event.notificationId);
      add(LoadHistorique(event.utilisateurId));
    } catch (e) {
      emit(NotificationError(_msg(e)));
    }
  }

  Future<void> _onMarquerToutesLues(
    MarquerToutesLues event,
    Emitter<NotificationState> emit,
  ) async {
    try {
      await repository.marquerToutesLues(event.utilisateurId);
      emit(
        NotificationSuccess('Toutes les notifications marquées comme lues.'),
      );
      add(LoadHistorique(event.utilisateurId));
    } catch (e) {
      emit(NotificationError(_msg(e)));
    }
  }

  Future<void> _onLoadConfiguration(
    LoadConfiguration event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      final config = await repository.getConfiguration();
      emit(ConfigurationLoaded(config));
    } catch (e) {
      emit(NotificationError(_msg(e)));
    }
  }

  Future<void> _onUpdateConfiguration(
    UpdateConfiguration event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      // ✅ FIX F-01 : Suppression de `id: 0` (int incompatible avec String?)
      // Le champ id est nullable (String?) — on ne le passe pas lors d'une
      // mise à jour. L'identifiant est géré côté serveur.
      final config = ConfigurationNotification(
        // id: null,  ← optionnel, c'est la valeur par défaut
        pushActive: event.pushActive,
        smsActive: event.smsActive,
        emailActive: event.emailActive,
        delaiReescaladeMin: event.delaiReescaladeMin,
        smtpConfigure: false,
        smsConfigure: false,
        fcmConfigure: false,
      );
      final updated = await repository.updateConfiguration(config);
      emit(NotificationSuccess('Configuration mise à jour avec succès.'));
      emit(ConfigurationLoaded(updated));
    } catch (e) {
      emit(NotificationError(_msg(e)));
    }
  }

  Future<void> _onTestCanal(
    TestCanal event,
    Emitter<NotificationState> emit,
  ) async {
    emit(NotificationLoading());
    try {
      await repository.testCanal(event.canal, event.cible);
      emit(
        NotificationSuccess('Test envoyé via ${event.canal} à ${event.cible}.'),
      );
      add(const LoadConfiguration());
    } catch (e) {
      emit(NotificationError(_msg(e)));
      add(const LoadConfiguration());
    }
  }

  String _msg(Object e) => e.toString().replaceFirst('Exception: ', '');
}
