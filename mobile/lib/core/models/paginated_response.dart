// lib/core/models/paginated_response.dart
//
// CORRECTIF I-04 : Modèle générique pour consommer les métadonnées de
// pagination retournées par le backend Laravel.
//
// Le backend retourne toujours :
// {
//   "succes": true,
//   "donnees": [...],
//   "meta": {
//     "page_courante": 1,
//     "total": 47,
//     "par_page": 20,
//     "derniere_page": 3
//   }
// }
//
// Sans ce modèle, l'infinite scroll ne sait pas s'il y a d'autres pages.

class PaginatedResponse<T> {
  final List<T> items;
  final int pageCourante;
  final int total;
  final int parPage;
  final int dernierePage;

  const PaginatedResponse({
    required this.items,
    required this.pageCourante,
    required this.total,
    required this.parPage,
    required this.dernierePage,
  });

  /// Indique si une page suivante existe.
  bool get hasMore => pageCourante < dernierePage;

  /// Numéro de la prochaine page (null si on est sur la dernière).
  int? get nextPage => hasMore ? pageCourante + 1 : null;

  /// Factory générique — le parseur d'item est fourni par l'appelant.
  ///
  /// Exemple d'utilisation :
  /// ```dart
  /// PaginatedResponse<AlerteModel>.fromJson(
  ///   json,
  ///   (item) => AlerteModel.fromJson(item),
  /// )
  /// ```
  factory PaginatedResponse.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic>) fromJsonItem,
  ) {
    // CORRECTIF I-01 : Lecture depuis la clé 'donnees' (convention backend FR)
    final rawItems = json['donnees'] as List<dynamic>? ?? [];
    final meta = json['meta'] as Map<String, dynamic>? ?? {};

    return PaginatedResponse<T>(
      items: rawItems
          .map((e) => fromJsonItem(e as Map<String, dynamic>))
          .toList(),
      pageCourante: (meta['page_courante'] as num?)?.toInt() ?? 1,
      total: (meta['total'] as num?)?.toInt() ?? rawItems.length,
      parPage: (meta['par_page'] as num?)?.toInt() ?? 20,
      dernierePage: (meta['derniere_page'] as num?)?.toInt() ?? 1,
    );
  }

  /// Crée une réponse vide (page 1, aucun résultat).
  factory PaginatedResponse.empty() {
    return const PaginatedResponse(
      items: [],
      pageCourante: 1,
      total: 0,
      parPage: 20,
      dernierePage: 1,
    );
  }
}
