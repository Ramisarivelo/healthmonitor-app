import 'package:equatable/equatable.dart';
import '../../data/models/medecin_model.dart';

abstract class MedecinEvent extends Equatable {
  const MedecinEvent();

  @override
  List<Object?> get props => [];
}

class LoadMedecins extends MedecinEvent {
  final String? search;
  const LoadMedecins({this.search});

  @override
  List<Object?> get props => [search];
}

class SearchMedecins extends MedecinEvent {
  final String query;
  const SearchMedecins(this.query);

  @override
  List<Object?> get props => [query];
}

class LoadMedecinDetail extends MedecinEvent {
  final String id;
  const LoadMedecinDetail(this.id);

  @override
  List<Object?> get props => [id];
}

class CreateMedecin extends MedecinEvent {
  final CreateMedecinRequest request;
  const CreateMedecin(this.request);

  @override
  List<Object?> get props => [request];
}

class UpdateMedecin extends MedecinEvent {
  final String id;
  final UpdateMedecinRequest request;
  const UpdateMedecin({required this.id, required this.request});

  @override
  List<Object?> get props => [id, request];
}

class DeleteMedecin extends MedecinEvent {
  final String id;
  const DeleteMedecin(this.id);

  @override
  List<Object?> get props => [id];
}

class ToggleStatutMedecin extends MedecinEvent {
  final String id;
  final bool activer;
  const ToggleStatutMedecin({required this.id, required this.activer});

  @override
  List<Object?> get props => [id, activer];
}

class ResetMedecinStatus extends MedecinEvent {
  const ResetMedecinStatus();
}
