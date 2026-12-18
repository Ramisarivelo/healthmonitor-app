abstract class FamilleEvent {
  const FamilleEvent();
}

// ── CORRECTIF : Suppression du token dans tous les événements ──────────────

/// Chargement initial du dashboard famille
class FamilleDashboardLoaded extends FamilleEvent {
  const FamilleDashboardLoaded();
}

/// Rafraîchissement (pull-to-refresh)
class FamilleDashboardRefreshed extends FamilleEvent {
  const FamilleDashboardRefreshed();
}

/// Sélection d'un proche pour voir son détail (paramètre nommé)
class FamilleProcheSelectionne extends FamilleEvent {
  final String patientId;
  const FamilleProcheSelectionne({required this.patientId});
}

/// Charger uniquement les alertes (paramètre nommé facultatif)
class FamilleAlertesChargees extends FamilleEvent {
  final bool nonVuesSeulement;
  const FamilleAlertesChargees({this.nonVuesSeulement = false});
}

/// Marquer une alerte comme vue (paramètre nommé requis)
class FamilleAlerteMarqueeVue extends FamilleEvent {
  final String alerteId;
  const FamilleAlerteMarqueeVue({required this.alerteId});
}
