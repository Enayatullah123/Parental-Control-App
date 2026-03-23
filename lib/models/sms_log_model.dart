class SmsLogModel {
  final String id;
  final String direction; // incoming | outgoing
  final String phoneNumber;
  final String messageSnippet;
  final DateTime timestamp;
  final bool synced;

  const SmsLogModel({
    required this.id,
    required this.direction,
    required this.phoneNumber,
    required this.messageSnippet,
    required this.timestamp,
    this.synced = false,
  });

  factory SmsLogModel.fromJson(Map<String, dynamic> json) {
    return SmsLogModel(
      id: (json['id'] ?? '') as String,
      direction: (json['direction'] ?? '') as String,
      phoneNumber: (json['phoneNumber'] ?? '') as String,
      messageSnippet: (json['messageSnippet'] ?? '') as String,
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        ((json['timestamp'] ?? 0) as num).toInt(),
      ),
      synced: (json['synced'] ?? false) as bool,
    );
  }

  factory SmsLogModel.fromMap(Map<String, dynamic> map) =>
      SmsLogModel.fromJson(map);

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'type': 'sms',
      'direction': direction,
      'phoneNumber': phoneNumber,
      'messageSnippet': messageSnippet,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'synced': synced,
    };
  }
}
