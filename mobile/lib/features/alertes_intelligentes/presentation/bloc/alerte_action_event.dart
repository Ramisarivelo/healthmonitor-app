import 'package:equatable/equatable.dart';

abstract class AlerteActionEvent extends Equatable {
  const AlerteActionEvent();

  @override
  List<Object?> get props => [];
}

class AcquitterAlerteEvent extends AlerteActionEvent {
  final String alerteId;

  const AcquitterAlerteEvent(this.alerteId);

  @override
  List<Object?> get props => [alerteId];
}

class ResoudreAlerteEvent extends AlerteActionEvent {
  final String alerteId;
  final String note;

  const ResoudreAlerteEvent(this.alerteId, this.note);

  @override
  List<Object?> get props => [alerteId, note];
}

class SignalerFauxPositifEvent extends AlerteActionEvent {
  final String alerteId;
  final String raison;

  const SignalerFauxPositifEvent(this.alerteId, this.raison);

  @override
  List<Object?> get props => [alerteId, raison];
}
