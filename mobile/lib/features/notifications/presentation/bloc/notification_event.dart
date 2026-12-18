import 'package:equatable/equatable.dart';

abstract class NotificationEvent extends Equatable {
  const NotificationEvent();

  @override
  List<Object?> get props => [];
}

class LoadHistorique extends NotificationEvent {
  final String utilisateurId;
  const LoadHistorique(this.utilisateurId);

  @override
  List<Object?> get props => [utilisateurId];
}

class MarquerNotificationLue extends NotificationEvent {
  final String utilisateurId;
  final String notificationId;
  const MarquerNotificationLue(this.utilisateurId, this.notificationId);

  @override
  List<Object?> get props => [utilisateurId, notificationId];
}

/// Marquer TOUTES les notifications comme lues d'un seul coup
class MarquerToutesLues extends NotificationEvent {
  final String utilisateurId;
  const MarquerToutesLues(this.utilisateurId);

  @override
  List<Object?> get props => [utilisateurId];
}

class LoadConfiguration extends NotificationEvent {
  const LoadConfiguration();
}

class UpdateConfiguration extends NotificationEvent {
  final bool pushActive;
  final bool smsActive;
  final bool emailActive;
  final int delaiReescaladeMin;

  const UpdateConfiguration({
    required this.pushActive,
    required this.smsActive,
    required this.emailActive,
    required this.delaiReescaladeMin,
  });

  @override
  List<Object?> get props => [
    pushActive,
    smsActive,
    emailActive,
    delaiReescaladeMin,
  ];
}

class TestCanal extends NotificationEvent {
  final String canal;
  final String cible;
  const TestCanal(this.canal, this.cible);

  @override
  List<Object?> get props => [canal, cible];
}
