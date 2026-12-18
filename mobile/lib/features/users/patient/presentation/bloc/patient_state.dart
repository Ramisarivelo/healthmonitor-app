import 'package:equatable/equatable.dart';
import '../../data/models/patient_model.dart';

abstract class PatientState extends Equatable {
  const PatientState();

  @override
  List<Object?> get props => [];
}

class PatientInitial extends PatientState {
  const PatientInitial();
}

class PatientLoading extends PatientState {
  const PatientLoading();
}

class PatientActionLoading extends PatientState {
  final List<PatientModel> currentPatients;

  const PatientActionLoading(this.currentPatients);

  @override
  List<Object> get props => [currentPatients];
}

class PatientsLoaded extends PatientState {
  final List<PatientModel> patients;

  const PatientsLoaded(this.patients);

  @override
  List<Object> get props => [patients];
}

class PatientDetailLoaded extends PatientState {
  final PatientModel patient;

  const PatientDetailLoaded(this.patient);

  @override
  List<Object> get props => [patient];
}

class PatientCreated extends PatientState {
  final PatientModel patient;

  const PatientCreated(this.patient);

  @override
  List<Object> get props => [patient];
}

class PatientUpdated extends PatientState {
  final PatientModel patient;

  const PatientUpdated(this.patient);

  @override
  List<Object> get props => [patient];
}

class PatientDeleted extends PatientState {
  final String id;

  const PatientDeleted(this.id);

  @override
  List<Object> get props => [id];
}

class PatientStatutChanged extends PatientState {
  final PatientModel patient;

  const PatientStatutChanged(this.patient);

  @override
  List<Object> get props => [patient];
}

class PatientAffecteSuccess extends PatientState {
  const PatientAffecteSuccess();
}

class PatientError extends PatientState {
  final String message;

  const PatientError(this.message);

  @override
  List<Object> get props => [message];
}
