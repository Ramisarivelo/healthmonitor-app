abstract class RapportEvent {}

class GetRapportMensuelEvent extends RapportEvent {
  final int mois;
  final int annee;
  GetRapportMensuelEvent({required this.mois, required this.annee});
}

class GetRapportPatientEvent extends RapportEvent {
  final String patientId;
  final int mois;
  final int annee;
  GetRapportPatientEvent({
    required this.patientId,
    required this.mois,
    required this.annee,
  });
}

class DownloadRapportPdfEvent extends RapportEvent {
  final String patientId;
  final int mois;
  final int annee;
  DownloadRapportPdfEvent({
    required this.patientId,
    required this.mois,
    required this.annee,
  });
}

class DownloadRapportExcelEvent extends RapportEvent {
  final String patientId;
  final int mois;
  final int annee;
  DownloadRapportExcelEvent({
    required this.patientId,
    required this.mois,
    required this.annee,
  });
}

class GetRapportGlobalEvent extends RapportEvent {
  final int? mois;
  final int? annee;
  GetRapportGlobalEvent({this.mois, this.annee});
}
