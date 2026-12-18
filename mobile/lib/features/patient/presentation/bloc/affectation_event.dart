import 'package:equatable/equatable.dart';

abstract class AffectationEvent extends Equatable {
  const AffectationEvent();
  @override
  List<Object?> get props => [];
}

/// Charger la liste des médecins disponibles (+ relation courante)
class LoadMedecins extends AffectationEvent {
  final String? recherche;
  const LoadMedecins({this.recherche});

  @override
  List<Object?> get props => [recherche];
}

/// Recherche live dans la liste
class RechercherMedecins extends AffectationEvent {
  final String query;
  const RechercherMedecins(this.query);

  @override
  List<Object?> get props => [query];
}

/// Envoyer une demande d'affectation au médecin
class EnvoyerDemandeAffectation extends AffectationEvent {
  final String medecinId;
  const EnvoyerDemandeAffectation(this.medecinId);

  @override
  List<Object?> get props => [medecinId];
}

/// Annuler une demande en attente
class AnnulerDemandeAffectation extends AffectationEvent {
  final String medecinId;
  const AnnulerDemandeAffectation(this.medecinId);

  @override
  List<Object?> get props => [medecinId];
}

/// Vérifier le statut de la demande pour un médecin donné
class VerifierStatutDemande extends AffectationEvent {
  final String medecinId;
  const VerifierStatutDemande(this.medecinId);

  @override
  List<Object?> get props => [medecinId];
}
