class Reward {
  const Reward({required this.id, required this.name, required this.description, required this.points, required this.stock, this.image});
  final int id;
  final String name;
  final String description;
  final int points;
  final int stock;
  final String? image;

  factory Reward.fromJson(Map<String, dynamic> json) => Reward(
    id: _toInt(json['reward_id'] ?? json['id_reward'] ?? json['id']),
    name: (json['name_reward'] ?? '').toString(),
    description: (json['description'] ?? '').toString(),
    points: _toInt(json['poin']),
    stock: _toInt(json['stok']),
    image: _nullableString(json['gambar']),
  );

  static int _toInt(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
  static String? _nullableString(dynamic value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }
}
