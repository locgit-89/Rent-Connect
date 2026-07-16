class RatingSummary {
  final double average;
  final int count;
  final int? myStars;

  RatingSummary({required this.average, required this.count, this.myStars});

  factory RatingSummary.fromJson(Map<String, dynamic> json) => RatingSummary(
    average: (json['average'] as num).toDouble(),
    count: json['count'] as int,
    myStars: json['myStars'] as int?,
  );
}
