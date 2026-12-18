import 'package:equatable/equatable.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

class LoadDashboard extends DashboardEvent {}

class AjouterMesureManuelle extends DashboardEvent {
  final Map<String, dynamic> donnees;

  const AjouterMesureManuelle({required this.donnees});

  @override
  List<Object?> get props => [donnees];
}
