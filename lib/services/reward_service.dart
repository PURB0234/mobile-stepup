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
}
