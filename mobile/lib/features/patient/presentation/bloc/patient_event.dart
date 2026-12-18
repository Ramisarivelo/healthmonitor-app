// ============================================================
// CHEMIN : mobile_flutter/lib/features/patient/presentation/bloc/patient_event.dart
//
// AJOUTS :
// - SignalerFauxPositif : signaler une alerte comme faux positif
// - UpdatePersonalInfo  : mise à jour infos personnelles (nom, email, tel)
// ============================================================

import 'package:equatable/equatable.dart';

abstract class PatientEvent extends Equatable {
  const PatientEvent();

  @override
  List<Object?> get props => [];
}

class FetchDashboard extends PatientEvent {
  const FetchDashboard();
}

class RefreshDashboard extends PatientEvent {
  const RefreshDashboard();
}

class SubmitVitalSign extends PatientEvent {
  final Map<String, dynamic> donnees;
  const SubmitVitalSign(this.donnees);

  @override
  List<Object?> get props => [donnees];
}

class FetchVitalHistory extends PatientEvent {
  final String? type;
  final String? periode;
  final DateTime? debut;
  final DateTime? fin;

  const FetchVitalHistory({this.type, this.periode, this.debut, this.fin});

  @override
  List<Object?> get props => [type, periode, debut, fin];
}

class FetchAlerts extends PatientEvent {
  final String? statut;
  const FetchAlerts({this.statut});

  @override
  List<Object?> get props => [statut];
}

class AcknowledgeAlert extends PatientEvent {
  final String alertId;
  const AcknowledgeAlert(this.alertId);

  @override
  List<Object?> get props => [alertId];
}

/// ✅ NOUVEAU : Signaler une alerte comme faux positif
class SignalerFauxPositif extends PatientEvent {
  final String alerteId;
  final String? raison;

  const SignalerFauxPositif({required this.alerteId, this.raison});

  @override
  List<Object?> get props => [alerteId, raison];
}

class UpdateProfile extends PatientEvent {
  final Map<String, dynamic> profileData;
  const UpdateProfile(this.profileData);

  @override
  List<Object?> get props => [profileData];
}

/// ✅ NOUVEAU : Mise à jour des infos personnelles (gestion de compte)
/// nom, prenom, email, telephone
class UpdatePersonalInfo extends PatientEvent {
  final String? nom;
  final String? prenom;
  final String? email;
  final String? telephone;

  const UpdatePersonalInfo({this.nom, this.prenom, this.email, this.telephone});

  @override
  List<Object?> get props => [nom, prenom, email, telephone];
}

class RepondreDemandeFamille extends PatientEvent {
  final String familleId;
  final bool accepter;

  const RepondreDemandeFamille({
    required this.familleId,
    required this.accepter,
  });

  @override
  List<Object?> get props => [familleId, accepter];
}
