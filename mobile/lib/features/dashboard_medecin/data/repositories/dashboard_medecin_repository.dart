import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../models/dashboard_medecin_models.dart';

/// Repository médecin — tous les appels utilisent Dio via [ApiService].
/// Le token Bearer est injecté automatiquement par l'intercepteur
/// dans [ApiService._internal()], donc AUCUN paramètre `token` n'est
/// nécessaire dans les méthodes.
abstract class DashboardMedecinRepository {
  Future<DashboardMedecinPayload> fetchDashboard();
  Future<List<PatientResumeMedecin>> fetchPatients({String? recherche});
  Future<PatientDetailMedecin> fetchDetailPatient(String patientId);
  Future<List<AlerteResumeMedecin>> fetchAlertes({
    String? statut,
    String? niveau,
  });
  Future<void> traiterAlerte(String alerteId, String action, {String? note});
  Future<List<DemandeAffectation>> fetchDemandesAffectation();
  Future<void> traiterDemandeAffectation(String patientId, bool accepter);
  Future<List<SeuilVital>> fetchSeuils(String patientId);
  Future<void> saveSeuils(String patientId, List<SeuilVital> seuils);
}

/// Payload regroupant statistiques + patients + alertes urgentes
class DashboardMedecinPayload {
  final DashboardMedecinStatistiques statistiques;
  final List<PatientResumeMedecin> patients;
  final List<AlerteResumeMedecin> alertesUrgentes;

  DashboardMedecinPayload({
    required this.statistiques,
    required this.patients,
    required this.alertesUrgentes,
  });
}

// Export public pour usage dans le BLoC
typedef DashboardMedecinData = DashboardMedecinPayload;

class DashboardMedecinRepositoryImpl implements DashboardMedecinRepository {
  final Dio _dio = ApiService.instance.dio;

  // ── Helpers internes ────────────────────────────────────────────────────

  /// Extrait une liste depuis une réponse { succes, donnees: List|Map{data} }
  List<dynamic> _extractList(
    Map<String, dynamic> data, {
    List<String> keys = const ['data'],
  }) {
    final donnees = data['donnees'];
    if (donnees is List) return donnees;
    if (donnees is Map<String, dynamic>) {
      for (final k in keys) {
        if (donnees[k] is List) return donnees[k] as List;
      }
      // dernière chance : première valeur qui est une liste
      for (final v in donnees.values) {
        if (v is List) return v;
      }
    }
    return [];
  }

  void _checkSuccess(Map<String, dynamic> data, String context) {
    if (data['succes'] != true) {
      throw ApiException(
        message: data['message']?.toString() ?? 'Erreur $context',
      );
    }
  }

  // ── Dashboard global ─────────────────────────────────────────────────────

  @override
  Future<DashboardMedecinData> fetchDashboard() async {
    try {
      // CORRECTIF : URL correcte
      final response = await _dio.get('/medecin/tableau-de-bord');
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'tableau de bord');

      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};

      // CORRECTIF : le backend retourne 'indicateurs' et 'patients_en_urgence'
      // On mappe 'indicateurs' vers 'statistiques'
      final indicateurs = donnees['indicateurs'] as Map<String, dynamic>? ?? {};
      final stats = DashboardMedecinStatistiques(
        totalPatients: _int(indicateurs['total_patients']),
        patientsUrgence: _int(indicateurs['patients_avec_urgence']),
        patientsAttention:
            _int(indicateurs['patients_avec_alerte']) -
            _int(indicateurs['patients_avec_urgence']),
        patientsStables: _int(indicateurs['patients_stables']),
        urgencesActives: _int(indicateurs['patients_avec_urgence']),
        alertesTotales: _int(indicateurs['patients_avec_alerte']),
        observance:
            (indicateurs['taux_observance_pct'] as num?)?.toDouble() ?? 0.0,
        demandesEnAttente: 0, // Sera mis à jour par une autre requête si besoin
      );

      // Patients en urgence (liste)
      final patientsRaw =
          donnees['patients_en_urgence'] as List<dynamic>? ?? [];
      final patients = patientsRaw
          .whereType<Map<String, dynamic>>()
          .map((e) => PatientResumeMedecin.fromJson(e))
          .toList();

      // Les alertes urgentes sont déjà dans la liste des patients
      // On retourne une liste vide pour alertesUrgentes car elles sont dans patients
      final alertes = <AlerteResumeMedecin>[];

      return DashboardMedecinPayload(
        statistiques: stats,
        patients: patients,
        alertesUrgentes: alertes,
      );
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Patients ──────────────────────────────────────────────────────────────

  @override
  Future<List<PatientResumeMedecin>> fetchPatients({String? recherche}) async {
    try {
      final params = <String, dynamic>{};
      if (recherche != null && recherche.isNotEmpty) {
        params['recherche'] = recherche;
      }

      // CORRECTIF : URL correcte
      final response = await _dio.get(
        '/medecin/patients',
        queryParameters: params.isEmpty ? null : params,
      );
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'liste patients');

      return _extractList(data, keys: ['patients', 'data'])
          .whereType<Map<String, dynamic>>()
          .map((e) => PatientResumeMedecin.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<PatientDetailMedecin> fetchDetailPatient(String patientId) async {
    try {
      final response = await _dio.get('/medecin/patients/$patientId');
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'détail patient');

      final donnees = data['donnees'] as Map<String, dynamic>? ?? data;
      return PatientDetailMedecin.fromJson(donnees);
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Alertes ───────────────────────────────────────────────────────────────

  @override
  Future<List<AlerteResumeMedecin>> fetchAlertes({
    String? statut,
    String? niveau,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (statut != null) params['statut'] = statut;
      if (niveau != null) params['niveau'] = niveau;

      // CORRECTIF : nouvelle route dédiée
      final response = await _dio.get(
        '/medecin/alertes',
        queryParameters: params.isEmpty ? null : params,
      );
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'alertes médecin');

      return _extractList(data, keys: ['alertes', 'data'])
          .whereType<Map<String, dynamic>>()
          .map((e) => AlerteResumeMedecin.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  /// [action] = 'acquitter' | 'resoudre' | 'faux_positif'
  @override
  Future<void> traiterAlerte(
    String alerteId,
    String action, {
    String? note,
  }) async {
    try {
      final body = <String, dynamic>{'statut': action};
      if (note != null && note.isNotEmpty) {
        body['note_resolution'] = note;
      }
      final response = await _dio.post(
        '/alertes/$alerteId/$action',
        data: body,
      );
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'traitement alerte');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Demandes d'affectation ────────────────────────────────────────────────

  @override
  Future<List<DemandeAffectation>> fetchDemandesAffectation() async {
    try {
      final response = await _dio.get('/medecin/demandes-affectation');
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'demandes affectation');

      return _extractList(data, keys: ['demandes', 'data'])
          .whereType<Map<String, dynamic>>()
          .map((e) => DemandeAffectation.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> traiterDemandeAffectation(
    String patientId,
    bool accepter,
  ) async {
    try {
      final endpoint = accepter
          ? '/medecin/demandes-affectation/$patientId/accepter'
          : '/medecin/demandes-affectation/$patientId/refuser';
      final response = await _dio.post(endpoint);
      final data = response.data as Map<String, dynamic>;
      _checkSuccess(data, 'traitement demande');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ── Seuils d'alerte ───────────────────────────────────────────────────────

  @override
  Future<List<SeuilVital>> fetchSeuils(String patientId) async {
    try {
      final response = await _dio.get('/medecin/patients/$patientId/seuils');
      final data = response.data as Map<String, dynamic>;

      if (data['succes'] != true) {
        return _defaultSeuils();
      }

      final donnees = data['donnees'] as Map<String, dynamic>? ?? {};
      final seuilsMap = donnees['seuils'] as Map<String, dynamic>? ?? {};

      // Le backend retourne un objet clé->valeur, on extrait les seuils personnalisés
      final List<SeuilVital> result = [];
      for (final entry in seuilsMap.entries) {
        final value = entry.value as Map<String, dynamic>;
        final seuil = value['seuil'] as Map<String, dynamic>?;
        if (seuil != null) {
          result.add(SeuilVital.fromJson(seuil));
        } else {
          // Utiliser les valeurs par défaut
          result.add(SeuilVital.defaults(entry.key));
        }
      }

      if (result.isEmpty) return _defaultSeuils();
      return result;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return _defaultSeuils();
      throw ApiException.fromDioException(e);
    }
  }

  @override
  Future<void> saveSeuils(String patientId, List<SeuilVital> seuils) async {
    try {
      // Le backend attend un body plat, pas une liste
      // On envoie chaque seuil un par un, ou on prépare un body pour un seul type
      // Dans le design actuel, on envoie un seul seuil par appel
      // Mais le BLoC envoie une liste, on va itérer
      for (final seuil in seuils) {
        final response = await _dio.post(
          '/medecin/patients/$patientId/seuils',
          data: seuil.toJson(),
        );
        final data = response.data as Map<String, dynamic>;
        _checkSuccess(data, 'sauvegarde seuils');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  List<SeuilVital> _defaultSeuils() => const [
    'frequence_cardiaque',
    'tension_arterielle',
    'temperature',
    'spo2',
    'glycemie',
  ].map((t) => SeuilVital.defaults(t)).toList();

  int _int(dynamic v) {
    if (v == null) return 0;
    if (v is int) return v;
    if (v is double) return v.toInt();
    return int.tryParse(v.toString()) ?? 0;
  }
}
