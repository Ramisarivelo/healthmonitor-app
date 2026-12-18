import 'package:equatable/equatable.dart';
import '../../data/models/patient_model.dart';

abstract class PatientEvent extends Equatable {
  const PatientEvent();

  @override
  List<Object?> get props => [];
}

class LoadPatients extends PatientEvent {
  final String? search;

  const LoadPatients({this.search});

  @override
  List<Object?> get props => [search];
}

class SearchPatients extends PatientEvent {
  final String query;

  const SearchPatients(this.query);

  @override
  List<Object> get props => [query];
}

class LoadPatientDetail extends PatientEvent {
  final String id;

  const LoadPatientDetail(this.id);

  @override
  List<Object> get props => [id];
}

class CreatePatient extends PatientEvent {
  final CreatePatientRequest request;

  const CreatePatient(this.request);

  @override
  List<Object> get props => [request];
}

class UpdatePatient extends PatientEvent {
  final String id;
  final UpdatePatientRequest request;

  const UpdatePatient(this.id, this.request);

  @override
  List<Object> get props => [id, request];
}

class DeletePatient extends PatientEvent {
  final String id;

  const DeletePatient(this.id);

  @override
  List<Object> get props => [id];
}

class ToggleStatutPatient extends PatientEvent {
  final String id;
  final bool activer;

  const ToggleStatutPatient(this.id, this.activer);

  @override
  List<Object> get props => [id, activer];
}

class AffecterPatientFamille extends PatientEvent {
  final String idPatient;
  final String idFamille;

  const AffecterPatientFamille({
    required this.idPatient,
    required this.idFamille,
  });

  @override
  List<Object> get props => [idPatient, idFamille];
}

class ResetPatientStatus extends PatientEvent {}
