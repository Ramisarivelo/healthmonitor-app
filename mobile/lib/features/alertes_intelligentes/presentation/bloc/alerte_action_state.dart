import 'package:equatable/equatable.dart';

abstract class AlerteActionState extends Equatable {
  const AlerteActionState();

  @override
  List<Object?> get props => [];
}

class AlerteActionInitial extends AlerteActionState {}

class AlerteActionLoading extends AlerteActionState {}

class AlerteActionSuccess extends AlerteActionState {
  final String message;

  const AlerteActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class AlerteActionError extends AlerteActionState {
  final String message;

  const AlerteActionError(this.message);

  @override
  List<Object?> get props => [message];
}
