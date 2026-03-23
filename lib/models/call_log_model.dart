class CallLogModel {
  final String id;
  final String direction; // incoming | outgoing | missed
  final String phoneNumber;
  final int durationSeconds;
  final DateTime timestamp;
  final bool synced;

  const CallLogModel({
    required this.id,
    required this.direction,
    required this.phoneNumber,
    required this.durationSeconds,
    required this.timestamp,
    this.synced = false,
  });

  factory CallLogModel.fromJson(Map<String, dynamic> json) {
    return CallLogModel(
      id: (json['id'] ?? '') as String,
      direction: (json['direction'] ?? '') as String,
      phoneNumber: (json['phoneNumber'] ?? '') as String,
      durationSeconds: ((json['duration'] ?? 0) as num).toInt(),
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        ((json['timestamp'] ?? 0) as num).toInt(),
      ),
      synced: (json['synced'] ?? false) as bool,
    );
  }

  factory CallLogModel.fromMap(Map<String, dynamic> map) =>
      CallLogModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': 'call',
      'direction': direction,
      'phoneNumber': phoneNumber,
      'duration': durationSeconds.toString(),
      'timestamp': timestamp.millisecondsSinceEpoch,
      'synced': synced,
    };
  }
}
