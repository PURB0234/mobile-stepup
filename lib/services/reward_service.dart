import '../models/redemption.dart';
import '../models/reward.dart';
import 'api_service.dart';

class RewardService {
  const RewardService(this._api);
  final ApiService _api;

  Future<List<Reward>> fetchRewards() async {
    final response = await _api.get('rewards');
    if (response['success'] == false) {
      throw ApiException(response['message']?.toString() ?? 'Gagal mengambil daftar reward.');
    }
    final data = response['data'];
    if (data is! List) throw const ApiException('Format daftar reward dari server tidak sesuai.');
    return data.whereType<Map<String, dynamic>>().map(Reward.fromJson).toList(growable: false);
  }

  Future<Reward> fetchReward(int id) async {
    final response = await _api.get('rewards/$id');
    if (response['success'] != true || response['data'] is! Map<String, dynamic>) {
      throw ApiException(response['message']?.toString() ?? 'Detail reward tidak tersedia.');
    }
    return Reward.fromJson(response['data'] as Map<String, dynamic>);
  }

  Future<void> createReward({
    required String name, required String description,
    required int points, required int stock, String? image, String? imageFilePath,
  }) async {
    final fields = <String, String>{
      'name_reward': name, 'description': description,
      'poin': points.toString(), 'stok': stock.toString(),
      if (imageFilePath == null && image != null && image.trim().isNotEmpty) 'gambar': image.trim(),
    };
    final response = imageFilePath != null && imageFilePath.isNotEmpty
        ? await _api.postMultipart('rewards', fields: fields, filePath: imageFilePath, authenticated: true)
        : await _api.post('rewards', authenticated: true, body: {
            'name_reward': name, 'description': description, 'poin': points,
            'stok': stock, if (image != null && image.trim().isNotEmpty) 'gambar': image.trim(),
          });
    if (response['success'] != true) {
      throw ApiException(response['message']?.toString() ?? 'Gagal menambahkan reward.');
    }
  }

  Future<void> updateReward(int id, {
    required String name, required String description,
    required int points, required int stock, String? image, String? imageFilePath,
  }) async {
    final fields = <String, String>{
      'name_reward': name, 'description': description,
      'poin': points.toString(), 'stok': stock.toString(),
      if (imageFilePath == null && image != null && image.trim().isNotEmpty) 'gambar': image.trim(),
    };
    final response = imageFilePath != null && imageFilePath.isNotEmpty
        ? await _api.postMultipart('rewards/$id', fields: fields, filePath: imageFilePath, authenticated: true, methodOverride: 'PUT')
        : await _api.put('rewards/$id', authenticated: true, body: {
            'name_reward': name, 'description': description, 'poin': points,
            'stok': stock, if (image != null && image.trim().isNotEmpty) 'gambar': image.trim(),
          });
    if (response['success'] != true) {
      throw ApiException(response['message']?.toString() ?? 'Gagal memperbarui reward.');
    }
  }

  Future<void> deleteReward(int id) async {
    final response = await _api.delete('rewards/$id', authenticated: true);
    if (response['success'] != true) {
      throw ApiException(response['message']?.toString() ?? 'Gagal menghapus reward.');
    }
  }

  Future<int> redeem(int rewardId) async {
    final response = await _api.post('rewards/redeem', body: {'reward_id': rewardId}, authenticated: true);
    if (response['success'] != true) {
      throw ApiException(response['message']?.toString() ?? 'Penukaran reward gagal.');
    }
    final data = response['data'];
    if (data is! Map<String, dynamic>) throw const ApiException('Respons penukaran reward tidak sesuai.');
    final points = data['sisa_poin'];
    return points is int ? points : int.tryParse(points?.toString() ?? '') ?? 0;
  }

  Future<List<Redemption>> fetchHistory(int userId) async {
    final response = await _api.get('users/$userId/redemptions', authenticated: true);
    if (response['success'] == false) {
      throw ApiException(response['message']?.toString() ?? 'Gagal mengambil riwayat penukaran.');
    }
    final data = response['data'];
    if (data is! List) throw const ApiException('Format riwayat penukaran tidak sesuai.');
    return data.whereType<Map<String, dynamic>>().map(Redemption.fromJson).toList(growable: false);
  }
}
