// ============================================================
// utilisateur_event.dart — Événements BLoC gestion utilisateurs
// ============================================================

import 'package:equatable/equatable.dart';
import '../../data/models/utilisateur_model.dart';

abstract class UtilisateurEvent extends Equatable {
  const UtilisateurEvent();
  @override
  List<Object?> get props => [];
}

// ── Chargement ───────────────────────────────────────────────────────────────

class ChargerUtilisateurs extends UtilisateurEvent {
  final FiltresUtilisateurs filtres;
  const ChargerUtilisateurs({this.filtres = const FiltresUtilisateurs()});
  @override
  List<Object?> get props => [filtres];
}

class ChargerPatients extends UtilisateurEvent {
  const ChargerPatients();
}

class ChargerMedecins extends UtilisateurEvent {
  const ChargerMedecins();
}

class ChargerFamille extends UtilisateurEvent {
  const ChargerFamille();
}

class ChargerDetailUtilisateur extends UtilisateurEvent {
  final String id;
  const ChargerDetailUtilisateur(this.id);
  @override
  List<Object?> get props => [id];
}

class RechercherUtilisateurs extends UtilisateurEvent {
  final String query;
  final String? role;
  const RechercherUtilisateurs(this.query, {this.role});
  @override
  List<Object?> get props => [query, role];
}

// ── CRUD ─────────────────────────────────────────────────────────────────────

class CreerUtilisateur extends UtilisateurEvent {
  final CreerUtilisateurRequest request;
  const CreerUtilisateur(this.request);
  @override
  List<Object?> get props => [request];
}

class MettreAJourUtilisateur extends UtilisateurEvent {
  final String id;
  final MettreAJourUtilisateurRequest request;
  const MettreAJourUtilisateur({required this.id, required this.request});
  @override
  List<Object?> get props => [id, request];
}

class SupprimerUtilisateur extends UtilisateurEvent {
  final String id;
  const SupprimerUtilisateur(this.id);
  @override
  List<Object?> get props => [id];
}

// ── Activation ───────────────────────────────────────────────────────────────

class ActiverCompte extends UtilisateurEvent {
  final String id;
  const ActiverCompte(this.id);
  @override
  List<Object?> get props => [id];
}

class DesactiverCompte extends UtilisateurEvent {
  final String id;
  const DesactiverCompte(this.id);
  @override
  List<Object?> get props => [id];
}

// ── Affectations ─────────────────────────────────────────────────────────────

class AffecterMedecin extends UtilisateurEvent {
  final String patientId;
  final String medecinId;
  const AffecterMedecin({required this.patientId, required this.medecinId});
  @override
  List<Object?> get props => [patientId, medecinId];
}

class RetirerMedecin extends UtilisateurEvent {
  final String patientId;
  final String medecinId;
  const RetirerMedecin({required this.patientId, required this.medecinId});
  @override
  List<Object?> get props => [patientId, medecinId];
}

class AffecterFamille extends UtilisateurEvent {
  final String patientId;
  final String familleId;
  final String lienParente;

  const AffecterFamille({
    required this.patientId,
    required this.familleId,
    required this.lienParente,
  });

  @override
  List<Object?> get props => [patientId, familleId, lienParente];
}

class RetirerFamille extends UtilisateurEvent {
  final String patientId;
  final String familleId;
  const RetirerFamille({required this.patientId, required this.familleId});
  @override
  List<Object?> get props => [patientId, familleId];
}

// ── Reset ─────────────────────────────────────────────────────────────────────

class ResetStatutUtilisateur extends UtilisateurEvent {
  const ResetStatutUtilisateur();
}
