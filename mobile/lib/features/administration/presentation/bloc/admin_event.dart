// mobile_flutter/lib/features/administration/presentation/bloc/admin_event.dart
//
// ============================================================
// CORRECTIONS APPLIQUÉES :
//
// ERR-01 [CRITIQUE] — Constructeurs non const → ajout de 'const' pour éviter
// les erreurs de réaffectation dans les tests.
// ============================================================

import 'package:equatable/equatable.dart';
import '../../data/models/configuration_notification_model.dart';
import '../../data/models/parametre_securite_model.dart';

abstract class AdminEvent extends Equatable {
  const AdminEvent();

  @override
  List<Object?> get props => [];
}

// ═══════════════════════════════════════════════════════════════════════════
//  ÉVÉNEMENTS ADMINISTRATION
// ═══════════════════════════════════════════════════════════════════════════

/// Événement pour charger toutes les données d'administration
/// (tableau de bord, statistiques, etc.)
class LoadAdminDataEvent extends AdminEvent {
  const LoadAdminDataEvent();

  @override
  List<Object?> get props => [];
}

/// Événement pour mettre à jour la configuration des notifications
class UpdateConfigNotificationsEvent extends AdminEvent {
  final ConfigurationNotificationModel config;

  const UpdateConfigNotificationsEvent(this.config);

  @override
  List<Object?> get props => [config];
}

/// Événement pour mettre à jour la configuration de sécurité
class UpdateConfigSecuriteEvent extends AdminEvent {
  final ParametreSecuriteModel config;

  const UpdateConfigSecuriteEvent(this.config);

  @override
  List<Object?> get props => [config];
}

/// Événement pour charger les logs système
class LoadLogsSystemeEvent extends AdminEvent {
  const LoadLogsSystemeEvent();

  @override
  List<Object?> get props => [];
}

/// Événement pour charger les logs d'audit
class LoadLogsAuditEvent extends AdminEvent {
  const LoadLogsAuditEvent();

  @override
  List<Object?> get props => [];
}

/// Événement pour charger les requêtes API
class LoadRequetesApiEvent extends AdminEvent {
  const LoadRequetesApiEvent();

  @override
  List<Object?> get props => [];
}

/// Événement pour recharger les données (rafraîchissement)
class RefreshAdminDataEvent extends AdminEvent {
  const RefreshAdminDataEvent();

  @override
  List<Object?> get props => [];
}

/// Événement pour charger les statistiques des utilisateurs
class LoadUserStatsEvent extends AdminEvent {
  final String? periode; // 'jour', 'semaine', 'mois', 'annee'

  const LoadUserStatsEvent({this.periode});

  @override
  List<Object?> get props => [periode];
}

/// Événement pour charger les statistiques des alertes
class LoadAlertStatsEvent extends AdminEvent {
  final String? periode;

  const LoadAlertStatsEvent({this.periode});

  @override
  List<Object?> get props => [periode];
}

/// Événement pour exporter un rapport
class ExportReportEvent extends AdminEvent {
  final String type; // 'pdf', 'csv', 'excel'
  final String? dateDebut;
  final String? dateFin;

  const ExportReportEvent({required this.type, this.dateDebut, this.dateFin});

  @override
  List<Object?> get props => [type, dateDebut, dateFin];
}

/// Événement pour supprimer des logs
class DeleteLogsEvent extends AdminEvent {
  final List<String> ids;
  final String? type; // 'systeme', 'audit', 'api'

  const DeleteLogsEvent({required this.ids, this.type});

  @override
  List<Object?> get props => [ids, type];
}

/// Événement pour vider le cache
class ClearCacheEvent extends AdminEvent {
  final String? type; // 'toutes', 'images', 'donnees', 'requetes'

  const ClearCacheEvent({this.type});

  @override
  List<Object?> get props => [type];
}

/// Événement pour changer l'état d'un service
class ToggleServiceEvent extends AdminEvent {
  final String serviceName;
  final bool enabled;

  const ToggleServiceEvent({required this.serviceName, required this.enabled});

  @override
  List<Object?> get props => [serviceName, enabled];
}

/// Événement pour mettre à jour un paramètre système
class UpdateSystemParamEvent extends AdminEvent {
  final String key;
  final dynamic value;

  const UpdateSystemParamEvent({required this.key, required this.value});

  @override
  List<Object?> get props => [key, value];
}
