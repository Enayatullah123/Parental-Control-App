class ScreenShareModel {
  final String id;
  final String childUid;
  final String parentUid;
  final Map<String, dynamic>? streamMeta;
  final DateTime startedAt;
  final DateTime? endedAt;
  final DateTime? allowedUntil;

  const ScreenShareModel({
    required this.id,
    required this.childUid,
    required this.parentUid,
    this.streamMeta,
    required this.startedAt,
    this.endedAt,
    this.allowedUntil,
  });

  factory ScreenShareModel.fromJson(Map<String, dynamic> json) {
    return ScreenShareModel(
      id: json['id'] as String,
      childUid: json['childUid'] as String,
      parentUid: json['parentUid'] as String,
      streamMeta: json['streamMeta'] as Map<String, dynamic>?,
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        (json['startedAt'] as num).toInt(),
      ),
      endedAt:
          json['endedAt'] != null
              ? DateTime.fromMillisecondsSinceEpoch(
                (json['endedAt'] as num).toInt(),
              )
              : null,
      allowedUntil:
          json['allowedUntil'] != null
              ? DateTime.fromMillisecondsSinceEpoch(
                (json['allowedUntil'] as num).toInt(),
              )
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'childUid': childUid,
      'parentUid': parentUid,
      'streamMeta': streamMeta,
      'startedAt': startedAt.millisecondsSinceEpoch,
      'endedAt': endedAt?.millisecondsSinceEpoch,
      'allowedUntil': allowedUntil?.millisecondsSinceEpoch,
    };
  }
}
