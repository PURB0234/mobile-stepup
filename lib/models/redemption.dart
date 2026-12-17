class Redemption {
  const Redemption({required this.id, required this.rewardName, required this.pointsUsed, required this.redeemedAt, this.rewardImage});
  final int id;
  final String rewardName;
  final int pointsUsed;
  final DateTime? redeemedAt;
  final String? rewardImage;

  factory Redemption.fromJson(Map<String, dynamic> json) {
    final rawReward = json['reward'];
    final reward = rawReward is Map<String, dynamic> ? rawReward : const <String, dynamic>{};
    return Redemption(
      id: _toInt(json['redemption_id'] ?? json['id']),
      rewardName: (reward['name_reward'] ?? json['nama_reward'] ?? 'Reward').toString(),
      pointsUsed: _toInt(json['poin_digunakan']),
      redeemedAt: DateTime.tryParse((json['tanggal_redeem'] ?? '').toString())?.toLocal(),
      rewardImage: _nullableString(reward['gambar']),
    );
  }

  static int _toInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
  static String? _nullableString(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }
}
