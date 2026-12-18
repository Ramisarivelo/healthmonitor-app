import '../../../../../core/network/api_client.dart';

class FamilleUserRepository {
  final ApiClient apiClient;

  FamilleUserRepository({required this.apiClient});

  Future<dynamic> getFamilles() async {
    return await apiClient.get('/familles');
  }

  Future<dynamic> getFamilleById(String id) async {
    return await apiClient.get('/familles/$id');
  }

  Future<dynamic> createFamille(Map<String, dynamic> data) async {
    return await apiClient.post('/familles', body: data);
  }

  Future<dynamic> updateFamille(String id, Map<String, dynamic> data) async {
    return await apiClient.put('/familles/$id', body: data);
  }

  Future<dynamic> deleteFamille(String id) async {
    return await apiClient.delete('/familles/$id');
  }
}
