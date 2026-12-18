import '../../data/models/lien_famille_model.dart';
import '../../data/models/notification_famille_model.dart';

abstract class FamilleState {}

class FamilleInitial extends FamilleState {}

class FamilleLoading extends FamilleState {}

class FamilleLoaded extends FamilleState {
  final List<LienFamilleModel> patients;
  final List<NotificationFamilleModel> urgences;

  FamilleLoaded({required this.patients, required this.urgences});
}

class FamilleError extends FamilleState {
  final String message;

  FamilleError({required this.message});
}
