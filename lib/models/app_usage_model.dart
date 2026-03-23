class AppUsageModel {
  final String packageName;
  final String appName;
  final double usageTime; // in seconds
  final int lastUsed; // timestamp
  final int? timestamp; // when this data was captured

  AppUsageModel({
    required this.packageName,
    required this.appName,
    required this.usageTime,
    required this.lastUsed,
    this.timestamp,
  });

  factory AppUsageModel.fromMap(Map<String, dynamic> map) {
    return AppUsageModel(
      packageName: map['packageName'] ?? '',
      appName: map['appName'] ?? '',
      usageTime: (map['usageTime'] ?? 0).toDouble(),
      lastUsed: map['lastUsed'] ?? 0,
      timestamp: map['timestamp'] as int?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'packageName': packageName,
      'appName': appName,
      'usageTime': usageTime,
      'lastUsed': lastUsed,
      'timestamp': timestamp ?? DateTime.now().millisecondsSinceEpoch,
    };
  }
}
