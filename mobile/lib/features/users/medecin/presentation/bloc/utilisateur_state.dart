// ============================================================
// utilisateur_state.dart — États BLoC gestion utilisateurs
// ============================================================

import 'package:equatable/equatable.dart';
import '../../data/models/utilisateur_model.dart';

abstract class UtilisateurState extends Equatable {
  const UtilisateurState();
  @override
  List<Object?> get props => [];
}

class UtilisateurInitial extends UtilisateurState {
  const UtilisateurInitial();
}

// ── Chargement ───────────────────────────────────────────────────────────────

class UtilisateurChargement extends UtilisateurState {
  const UtilisateurChargement();
}

/// Action en cours (création, mise à jour, suppression, affectation…)
/// On garde la liste courante pour ne pas vider l'écran
class UtilisateurActionEnCours extends UtilisateurState {
  final List<UtilisateurModel> utilisateurs;
  const UtilisateurActionEnCours(this.utilisateurs);
  @override
  List<Object?> get props => [utilisateurs];
}

// ── Succès chargement liste ───────────────────────────────────────────────────

class UtilisateursCharges extends UtilisateurState {
  final List<UtilisateurModel> utilisateurs;
  const UtilisateursCharges(this.utilisateurs);
  @override
  List<Object?> get props => [utilisateurs];
}

class UtilisateurDetailCharge extends UtilisateurState {
  final UtilisateurModel utilisateur;
  const UtilisateurDetailCharge(this.utilisateur);
  @override
  List<Object?> get props => [utilisateur];
}

// ── Succès actions ───────────────────────────────────────────────────────────

class UtilisateurCree extends UtilisateurState {
  final UtilisateurModel utilisateur;
  const UtilisateurCree(this.utilisateur);
  @override
  List<Object?> get props => [utilisateur];
}

class UtilisateurMisAJour extends UtilisateurState {
  final UtilisateurModel utilisateur;
  const UtilisateurMisAJour(this.utilisateur);
  @override
  List<Object?> get props => [utilisateur];
}

class UtilisateurSupprime extends UtilisateurState {
  final String id;
  const UtilisateurSupprime(this.id);
  @override
  List<Object?> get props => [id];
}

class CompteActive extends UtilisateurState {
  final UtilisateurModel utilisateur;
  const CompteActive(this.utilisateur);
  @override
  List<Object?> get props => [utilisateur];
}

class CompteDesactive extends UtilisateurState {
  final UtilisateurModel utilisateur;
  const CompteDesactive(this.utilisateur);
  @override
  List<Object?> get props => [utilisateur];
}

class AffectationReussie extends UtilisateurState {
  final String message;
  const AffectationReussie(this.message);
  @override
  List<Object?> get props => [message];
}

class RetraitAffectationReussi extends UtilisateurState {
  final String message;
  const RetraitAffectationReussi(this.message);
  @override
  List<Object?> get props => [message];
}

// ── Erreur ───────────────────────────────────────────────────────────────────

class UtilisateurErreur extends UtilisateurState {
  final String message;
  const UtilisateurErreur(this.message);
  @override
  List<Object?> get props => [message];
}
