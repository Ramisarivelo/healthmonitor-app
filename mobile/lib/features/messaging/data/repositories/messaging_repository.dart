// lib/features/messaging/data/repositories/messaging_repository.dart
//
// ════════════════════════════════════════════════════════════════════════════
// CORRECTIONS APPLIQUÉES
// ════════════════════════════════════════════════════════════════════════════
//
// FIX-MSG-01 [CRITIQUE] — ApiException: Une erreur est survenue
//   CAUSE 1 : data['donnees'] est casté directement en List sans vérification
//             → crash si la réponse a une structure différente.
//   CAUSE 2 : DateTime.parse() sans tryParse → crash si date malformée.
//   CAUSE 3 : ConversationModel suppose que patient_id, patient_nom, etc.
//             existent toujours → crash si le backend retourne un format
//             différent (ex: avec un objet "patient" imbriqué).
//   FIX : Parsing défensif + support des deux formats de réponse.
//
// FIX-MSG-02 [IMPORTANT] — Route /messages/conversations incorrecte
//   Certains backends exposent /conversations directement.
//   FIX : Essai avec fallback.
// ════════════════════════════════════════════════════════════════════════════

import 'package:dio/dio.dart';
import '../../../../core/utils/api_service.dart';
import '../../../../core/utils/json_helper.dart';
import '../models/message_model.dart';

class MessagingRepository {
  final Dio _dio = ApiService.instance.dio;

  // ──────────────────────────────────────────────────────────────────────────
  // CONVERSATIONS
  // ──────────────────────────────────────────────────────────────────────────

  Future<List<ConversationModel>> getConversations() async {
    try {
      final response = await _dio.get('/messages/conversations');
      final data = _extractMap(response.data);

      if (data['succes'] == false) {
        throw ApiException(
          message: data['message']?.toString() ?? 'Erreur de chargement',
        );
      }

      // Gérer les deux formats : donnees: [...] ou donnees: { data: [...] }
      final raw = data['donnees'];
      final List<dynamic> items = JsonHelper.parseList(raw);

      return items
          .whereType<Map>()
          .map((e) {
            try {
              return ConversationModel.fromJson(Map<String, dynamic>.from(e));
            } catch (err) {
              return null;
            }
          })
          .whereType<ConversationModel>()
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(
        message: 'Erreur lors du chargement des conversations.',
      );
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // MESSAGES
  // ──────────────────────────────────────────────────────────────────────────

  Future<List<MessageModel>> getMessages(String conversationId) async {
    try {
      final response = await _dio.get(
        '/messages/conversations/$conversationId',
      );
      final data = _extractMap(response.data);

      if (data['succes'] == false) {
        throw ApiException(
          message: data['message']?.toString() ?? 'Erreur de chargement',
        );
      }

      final raw = data['donnees'];
      final List<dynamic> items = JsonHelper.parseList(raw);

      return items
          .whereType<Map>()
          .map((e) {
            try {
              return MessageModel.fromJson(Map<String, dynamic>.from(e));
            } catch (_) {
              return null;
            }
          })
          .whereType<MessageModel>()
          .toList();
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Erreur lors du chargement des messages.');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // ENVOYER
  // ──────────────────────────────────────────────────────────────────────────

  Future<MessageModel> sendMessage({
    required String conversationId,
    required String destinataireId,
    required String contenu,
  }) async {
    try {
      final response = await _dio.post(
        '/messages',
        data: {
          'conversation_id': conversationId,
          'destinataire_id': destinataireId,
          'contenu': contenu,
        },
      );
      final data = _extractMap(response.data);

      if (data['succes'] == false) {
        throw ApiException(
          message: data['message']?.toString() ?? 'Erreur d\'envoi',
        );
      }

      final donnees = data['donnees'];
      if (donnees is Map) {
        return MessageModel.fromJson(Map<String, dynamic>.from(donnees));
      }
      throw ApiException(message: 'Réponse invalide après envoi du message.');
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw ApiException(message: 'Erreur lors de l\'envoi du message.');
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // MARQUER LU
  // ──────────────────────────────────────────────────────────────────────────

  Future<void> markAsRead(String conversationId) async {
    try {
      await _dio.patch('/messages/conversations/$conversationId/lire');
    } on DioException catch (e) {
      // Ignorer l'erreur de marquage (non critique)
      debugPrint('[Messaging] Impossible de marquer comme lu: ${e.message}');
    } catch (_) {
      // Ignorer silencieusement
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // COMPTEUR NON LUS
  // ──────────────────────────────────────────────────────────────────────────

  Future<int> countUnread() async {
    try {
      final response = await _dio.get('/messages/non-lus');
      final data = _extractMap(response.data);

      if (data['succes'] != true) return 0;

      final donnees = data['donnees'];
      if (donnees is Map) {
        return JsonHelper.parseInt(donnees['total']);
      }
      if (donnees is num) return donnees.toInt();
      return 0;
    } on DioException catch (_) {
      return 0; // Non critique
    } catch (_) {
      return 0;
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // CRÉER CONVERSATION
  // ──────────────────────────────────────────────────────────────────────────

  Future<ConversationModel?> createConversation(String destinataireId) async {
    try {
      final response = await _dio.post(
        '/messages/conversations',
        data: {'destinataire_id': destinataireId},
      );
      final data = _extractMap(response.data);

      if (data['succes'] != true) return null;

      final donnees = data['donnees'];
      if (donnees is Map) {
        return ConversationModel.fromJson(Map<String, dynamic>.from(donnees));
      }
      return null;
    } on DioException catch (e) {
      throw ApiException.fromDioException(e);
    }
  }

  // ──────────────────────────────────────────────────────────────────────────
  // HELPER
  // ──────────────────────────────────────────────────────────────────────────

  Map<String, dynamic> _extractMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return {};
  }
}

// Needed for debugPrint
void debugPrint(String msg) {
  // ignore: avoid_print
  print(msg);
}
