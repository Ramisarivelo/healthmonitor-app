import 'package:equatable/equatable.dart';
import '../../domain/usecases/update_recommandation_status_usecase.dart';

abstract class RecommandationEvent extends Equatable {
  const RecommandationEvent();

  @override
  List<Object?> get props => [];
}

// ── Chargement ──────────────────────────────────────────────────────────────────

class LoadRecommandations extends RecommandationEvent {
  final String? statut;
  final String? type;
  final String? priorite;
  final String? patientId;
  final bool? activesSeulement;
  final String? dateDebut;
  final String? dateFin;

  const LoadRecommandations({
    this.statut,
    this.type,
    this.priorite,
    this.patientId,
    this.activesSeulement,
    this.dateDebut,
    this.dateFin,
  });

  @override
  List<Object?> get props => [
    statut,
    type,
    priorite,
    patientId,
    activesSeulement,
    dateDebut,
    dateFin,
  ];
}

class LoadRecommandationDetail extends RecommandationEvent {
  final String id;

  const LoadRecommandationDetail(this.id);

  @override
  List<Object?> get props => [id];
}

class LoadUrgentesNonVues extends RecommandationEvent {}

class LoadCompteurActives extends RecommandationEvent {}

// ── CRUD ──────────────────────────────────────────────────────────────────────

class CreateRecommandation extends RecommandationEvent {
  final String patientId;
  final String titre;
  final String description;
  final String? type;
  final String? priorite;
  final DateTime? dateRecommandation;
  final DateTime? dateEcheance;
  final String? notes;

  const CreateRecommandation({
    required this.patientId,
    required this.titre,
    required this.description,
    this.type,
    this.priorite,
    this.dateRecommandation,
    this.dateEcheance,
    this.notes,
  });

  @override
  List<Object?> get props => [
    patientId,
    titre,
    description,
    type,
    priorite,
    dateRecommandation,
    dateEcheance,
    notes,
  ];
}

class UpdateRecommandation extends RecommandationEvent {
  final String id;
  final String? titre;
  final String? description;
  final String? type;
  final String? priorite;
  final DateTime? dateRecommandation;
  final DateTime? dateEcheance;
  final String? notes;

  const UpdateRecommandation({
    required this.id,
    this.titre,
    this.description,
    this.type,
    this.priorite,
    this.dateRecommandation,
    this.dateEcheance,
    this.notes,
  });

  @override
  List<Object?> get props => [
    id,
    titre,
    description,
    type,
    priorite,
    dateRecommandation,
    dateEcheance,
    notes,
  ];
}

class DeleteRecommandation extends RecommandationEvent {
  final String id;

  const DeleteRecommandation(this.id);

  @override
  List<Object?> get props => [id];
}

// ── Changement de statut ──────────────────────────────────────────────────────

class ChangeRecommandationStatus extends RecommandationEvent {
  final String id;
  final RecommandationStatusAction action;
  final String? notes;
  final String? motif;

  const ChangeRecommandationStatus({
    required this.id,
    required this.action,
    this.notes,
    this.motif,
  });

  @override
  List<Object?> get props => [id, action, notes, motif];
}

// ── Reset ──────────────────────────────────────────────────────────────────────

class ResetRecommandationStatus extends RecommandationEvent {}
