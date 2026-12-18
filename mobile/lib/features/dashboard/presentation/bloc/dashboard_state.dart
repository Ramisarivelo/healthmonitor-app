import 'package:equatable/equatable.dart';
import 'package:mobile_flutter/features/dashboard/data/models/dashboard_model.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitial extends DashboardState {}

class DashboardLoading extends DashboardState {}

class DashboardLoaded extends DashboardState {
  final DashboardModel dashboard;

  const DashboardLoaded({required this.dashboard});

  @override
  List<Object?> get props => [dashboard];
}

class DashboardError extends DashboardState {
  final String message;

  const DashboardError({required this.message});

  @override
  List<Object?> get props => [message];
}

class DashboardActionSuccess extends DashboardState {
  final String message;

  const DashboardActionSuccess({required this.message});

  @override
  List<Object?> get props => [message];
}
