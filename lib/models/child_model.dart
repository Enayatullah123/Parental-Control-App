class ChildModel {
  final String uid;
  final String name;
  final String email;
  final String? deviceModel;
  final bool isOnline;
  final DateTime? lastSeen;
  final String? parentId;

  ChildModel({
    required this.uid,
    required this.name,
    required this.email,
    this.deviceModel,
    this.isOnline = false,
    this.lastSeen,
    this.parentId,
  });

  factory ChildModel.fromMap(Map<String, dynamic> map) {
    return ChildModel(
      uid: map['uid'] as String? ?? '',
      name:
          map['name'] as String? ?? map['displayName'] as String? ?? 'Unknown',
      email: map['email'] as String? ?? '',
      deviceModel: map['deviceModel'] as String?,
      isOnline: map['isOnline'] as bool? ?? false,
      lastSeen:
          map['lastSeen'] != null
              ? (map['lastSeen'] is int
                  ? DateTime.fromMillisecondsSinceEpoch(map['lastSeen'] as int)
                  : (map['lastSeen'] as dynamic).toDate())
              : null,
      parentId: map['parentId'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'deviceModel': deviceModel,
      'isOnline': isOnline,
      'lastSeen': lastSeen?.millisecondsSinceEpoch,
      'parentId': parentId,
    };
  }

  ChildModel copyWith({
    String? uid,
    String? name,
    String? email,
    String? deviceModel,
    bool? isOnline,
    DateTime? lastSeen,
    String? parentId,
  }) {
    return ChildModel(
      uid: uid ?? this.uid,
      name: name ?? this.name,
      email: email ?? this.email,
      deviceModel: deviceModel ?? this.deviceModel,
      isOnline: isOnline ?? this.isOnline,
      lastSeen: lastSeen ?? this.lastSeen,
      parentId: parentId ?? this.parentId,
    );
  }

  /// Check if child was seen recently (within last 5 minutes)
  bool get isRecentlyActive {
    if (lastSeen == null) return false;
    return DateTime.now().difference(lastSeen!) < const Duration(minutes: 5);
  }

  /// Get status text
  String get statusText {
    if (isOnline || isRecentlyActive) {
      return 'Online';
    } else if (lastSeen != null) {
      final diff = DateTime.now().difference(lastSeen!);
      if (diff.inMinutes < 60) {
        return '${diff.inMinutes}m ago';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h ago';
      } else {
        return '${diff.inDays}d ago';
      }
    }
    return 'Offline';
  }
}
