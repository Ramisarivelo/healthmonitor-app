// lib/features/patient/data/repositories/affectation_repository.dart
// ✅ CORRECTION : getMedecinActuel gère un objet au lieu d'une liste

import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';

class DemandeStatut {
  static const String enAttente = 'en_attente';
  static const String acceptee = 'acceptee';
  static const String refusee = 'refusee';
  static const String aucune = 'aucune';
}

class RelationMedecin {
  final String medecinId;
  final String medecinNom;
  final String medecinPrenom;
  final String medecinEmail;
  final String? medecinSpecialite;
  final String? medecinTelephone;
  final String statut;
  final DateTime? dateAffectation;

  RelationMedecin({
    required this.medecinId,
    required this.medecinNom,
    required this.medecinPrenom,
    required this.medecinEmail,
    this.medecinSpecialite,
    this.medecinTelephone,
    required this.statut,
    this.dateAffectation,
  });

  String get nomComplet => '$medecinPrenom $medecinNom';
  bool get estActif => statut == DemandeStatut.acceptee;
  bool get enAttente => statut == DemandeStatut.enAttente;

  factory RelationMedecin.fromJson(Map<String, dynamic> json) {
    final m = json['medecin'] as Map<String, dynamic>? ?? json;
    return RelationMedecin(
      medecinId: m['id']?.toString() ?? '',
      medecinNom: m['nom']?.toString() ?? '',
      medecinPrenom: m['prenom']?.toString() ?? '',
      medecinEmail: m['email']?.toString() ?? '',
      medecinSpecialite: m['specialite']?.toString(),
      medecinTelephone: m['telephone']?.toString(),
      statut: json['statut']?.toString() ?? DemandeStatut.aucune,
      dateAffectation: json['date_affectation'] != null
          ? DateTime.tryParse(json['date_affectation'].toString())
          : null,
    );
  }
}

class AffectationRepository {
  final Dio _dio = ApiService.instance.dio;

  Future<void> envoyerDemande(String medecinId) async {
    try {
      final response = await _dio.post(
        '/affectations/demander',
        data: {'medecin_id': medecinId},
      );
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Impossible d\'envoyer la demande.');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  Future<void> annulerDemande(String medecinId) async {
    try {
      final response = await _dio.delete('/affectations/$medecinId/annuler');
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) {
        throw Exception(data['message'] ?? 'Impossible d\'annuler la demande.');
      }
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ✅ CORRECTION : gestion du cas où donnees est un objet
  Future<RelationMedecin?> getMedecinActuel() async {
    try {
      final response = await _dio.get('/affectations/mon-medecin');
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) return null;

      final donnees = data['donnees'];
      if (donnees == null) return null;
      // Si donnees est un Map, on le parse directement
      if (donnees is Map<String, dynamic>) {
        return RelationMedecin.fromJson(donnees);
      }
      // Si c'était une liste (ancien format), on prend le premier élément
      if (donnees is List && donnees.isNotEmpty) {
        return RelationMedecin.fromJson(donnees.first as Map<String, dynamic>);
      }
      return null;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw ApiException.fromDioException(e);
    }
  }

  Future<String> getStatutDemande(String medecinId) async {
    try {
      final response = await _dio.get('/affectations/$medecinId/statut');
      final data = response.data as Map<String, dynamic>;
      if (data['succes'] != true) return DemandeStatut.aucune;
      return (data['donnees']?['statut'] ?? DemandeStatut.aucune).toString();
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return DemandeStatut.aucune;
      throw ApiException.fromDioException(e);
    }
  }
}
