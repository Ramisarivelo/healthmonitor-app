import 'package:equatable/equatable.dart';
import '../../data/models/medecin_model.dart';

abstract class MedecinState extends Equatable {
  const MedecinState();

  @override
  List<Object?> get props => [];
}

class MedecinInitial extends MedecinState {
  const MedecinInitial();
}

class MedecinLoading extends MedecinState {
  const MedecinLoading();
}

class MedecinActionLoading extends MedecinState {
  final List<MedecinModel> medecins;
  const MedecinActionLoading(this.medecins);

  @override
  List<Object?> get props => [medecins];
}

class MedecinsLoaded extends MedecinState {
  final List<MedecinModel> medecins;
  const MedecinsLoaded(this.medecins);

  @override
  List<Object?> get props => [medecins];
}

class MedecinDetailLoaded extends MedecinState {
  final MedecinModel medecin;
  const MedecinDetailLoaded(this.medecin);

  @override
  List<Object?> get props => [medecin];
}

class MedecinCreated extends MedecinState {
  final MedecinModel medecin;
  const MedecinCreated(this.medecin);

  @override
  List<Object?> get props => [medecin];
}

class MedecinUpdated extends MedecinState {
  final MedecinModel medecin;
  const MedecinUpdated(this.medecin);

  @override
  List<Object?> get props => [medecin];
}

class MedecinDeleted extends MedecinState {
  final String id;
  const MedecinDeleted(this.id);

  @override
  List<Object?> get props => [id];
}

class MedecinStatutChanged extends MedecinState {
  final MedecinModel medecin;
  const MedecinStatutChanged(this.medecin);

  @override
  List<Object?> get props => [medecin];
}

class MedecinError extends MedecinState {
  final String message;
  const MedecinError(this.message);

  @override
  List<Object?> get props => [message];
}
