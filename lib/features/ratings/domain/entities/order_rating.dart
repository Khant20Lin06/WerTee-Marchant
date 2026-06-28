class OrderRating {
  const OrderRating({
    required this.id,
    required this.raterType,
    required this.targetType,
    required this.score,
    this.comment,
    required this.createdAt,
  });

  final String id;
  final String raterType;
  final String targetType;
  final int score;
  final String? comment;
  final DateTime createdAt;

  factory OrderRating.fromJson(Map<String, dynamic> json) {
    return OrderRating(
      id: json['id'] as String? ?? '',
      raterType: json['raterType'] as String? ?? '',
      targetType: json['targetType'] as String? ?? '',
      score: (json['score'] as num?)?.toInt() ?? 0,
      comment: json['comment'] as String?,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
