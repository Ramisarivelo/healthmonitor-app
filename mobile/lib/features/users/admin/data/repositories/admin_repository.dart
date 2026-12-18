import '../../../../../core/network/api_client.dart';

class AdminRepository {
  final ApiClient apiClient;

  AdminRepository({required this.apiClient});

  Future<dynamic> getAdmins() async {
    return await apiClient.get('/admins');
  }

  Future<dynamic> getAdminById(String id) async {
    return await apiClient.get('/admins/$id');
  }

  Future<dynamic> createAdmin(Map<String, dynamic> data) async {
    return await apiClient.post('/admins', body: data);
  }

  Future<dynamic> updateAdmin(String id, Map<String, dynamic> data) async {
    return await apiClient.put('/admins/$id', body: data);
  }

  Future<dynamic> deleteAdmin(String id) async {
    return await apiClient.delete('/admins/$id');
  }
}
