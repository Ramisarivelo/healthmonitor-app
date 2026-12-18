import 'package:equatable/equatable.dart';

abstract class AlerteListEvent extends Equatable {
  const AlerteListEvent();

  @override
  List<Object?> get props => [];
}

class LoadAlertes extends AlerteListEvent {
  final bool? estActive;
  final String? niveau;

  const LoadAlertes({this.estActive, this.niveau});

  @override
  List<Object?> get props => [estActive, niveau];
}

class FilterAlertes extends AlerteListEvent {
  final bool? estActive;
  final String? niveau;

  const FilterAlertes({this.estActive, this.niveau});

  @override
  List<Object?> get props => [estActive, niveau];
}

class RefreshAlertes extends AlerteListEvent {}
