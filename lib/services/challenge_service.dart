import '../models/challenge.dart';
import 'api_service.dart';

class ChallengeService {
  const ChallengeService(this.api);
  final ApiService api;

  Future<List<Challenge>> getChallenges() async {
    final response = await api.get('challenges');
    final data = response['data'];
    if (data is! List) throw const ApiException('Format daftar challenge tidak sesuai.');
    return data.whereType<Map>().map((item) => Challenge.fromJson(Map<String, dynamic>.from(item))).toList();
  }

  Future<void> join(int id) async {
    await api.post('challenges/$id/join', authenticated: true);
  }

  Future<Map<String, dynamic>> updateProgress({required int id, required int progress}) async {
    final response = await api.post('challenges/$id/log_progress', body: {'progress': progress}, authenticated: true);
    final data = response['data'];
    if (data is! Map) throw const ApiException('Respons progres challenge tidak sesuai.');
    return Map<String, dynamic>.from(data);
  }
}
