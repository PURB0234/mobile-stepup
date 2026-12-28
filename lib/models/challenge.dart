class Challenge {
  const Challenge({required this.id, required this.title, required this.description, required this.goalType, required this.goalValue, required this.rewardPoints, required this.status, this.participantsCount = 0, this.currentProgress = 0, this.completionStatus});
  final int id, goalValue, rewardPoints, participantsCount, currentProgress;
  final String title, description, goalType, status;
  final String? completionStatus;
  bool get isJoined => completionStatus != null;
  bool get isCompleted => completionStatus == 'completed';
  String get unitLabel {
    switch (goalType.toLowerCase()) {
      case 'steps': case 'step': return 'langkah';
      case 'distance': return 'km';
      case 'active_minutes': case 'minutes': return 'menit aktif';
      default: return goalType.replaceAll('_', ' ');
    }
  }
  factory Challenge.fromJson(Map<String, dynamic> json) => Challenge(
    id: _int(json['challenge_id'] ?? json['id']),
    title: (json['title'] ?? 'Challenge').toString(),
    description: (json['description'] ?? '').toString(),
    goalType: (json['goal_type'] ?? 'steps').toString(),
    goalValue: _int(json['goal_value']),
    rewardPoints: _int(json['reward_points']),
    status: (json['status'] ?? 'active').toString(),
    participantsCount: _int(json['participants_count']),
    currentProgress: _int(json['current_progress']),
    completionStatus: json['completion_status']?.toString(),
  );
  Challenge copyWith({int? currentProgress, String? completionStatus}) => Challenge(
    id: id, title: title, description: description, goalType: goalType,
    goalValue: goalValue, rewardPoints: rewardPoints, status: status,
    participantsCount: participantsCount,
    currentProgress: currentProgress ?? this.currentProgress,
    completionStatus: completionStatus ?? this.completionStatus,
  );

  static int _int(dynamic value) => value is int ? value : int.tryParse(value?.toString() ?? '') ?? 0;
}
