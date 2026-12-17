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
