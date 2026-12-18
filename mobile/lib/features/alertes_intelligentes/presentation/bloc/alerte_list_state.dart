import 'package:equatable/equatable.dart';
import '../../data/models/alerte_model.dart';

abstract class AlerteListState extends Equatable {
  const AlerteListState();

  @override
  List<Object?> get props => [];
}

class AlerteListInitial extends AlerteListState {}

class AlerteListLoading extends AlerteListState {}

class AlerteListLoaded extends AlerteListState {
  final List<AlerteModel> alertes;

  const AlerteListLoaded(this.alertes);

  @override
  List<Object?> get props => [alertes];
}

class AlerteListError extends AlerteListState {
  final String message;

  const AlerteListError(this.message);

  @override
  List<Object?> get props => [message];
}
