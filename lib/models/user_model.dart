enum AppRole { parent, child }

class UserStatus {
  final int lastSeen;
  final bool isInstalled;
  final String? appVersion;

  const UserStatus({
    required this.lastSeen,
    this.isInstalled = true,
    this.appVersion,
  });

  factory UserStatus.fromJson(Map<String, dynamic> json) {
    return UserStatus(
      lastSeen: (json['lastSeen'] ?? 0) as int,
      isInstalled: (json['isInstalled'] ?? true) as bool,
      appVersion: json['appVersion'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'lastSeen': lastSeen,
      'isInstalled': isInstalled,
      'appVersion': appVersion,
    };
  }
}

class UserModel {
  final String uid;
  final AppRole role;
  final String? displayName;
  final String? email;
  final String? parentId;
  final List<String> childrenIds;
  final String? deviceId;
  final Map<String, dynamic>? consent;
  final String? fcmToken;
  final UserStatus? status;

  const UserModel({
    required this.uid,
    required this.role,
    this.displayName,
    this.email,
    this.parentId,
    this.childrenIds = const <String>[],
    this.deviceId,
    this.consent,
    this.fcmToken,
    this.status,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      uid: (json['uid'] ?? '') as String,
      role:
          (json['role'] ?? '') as String == 'parent'
              ? AppRole.parent
              : AppRole.child,
      displayName: (json['displayName'] ?? '') as String?,
      email: (json['email'] ?? '') as String?,
      parentId: (json['parentId'] ?? '') as String?,
      childrenIds:
          (json['childrenIds'] as List<dynamic>?)?.cast<String>() ?? <String>[],
      deviceId: (json['deviceId'] ?? '') as String?,
      consent: json['consent'] as Map<String, dynamic>?,
      fcmToken: json['fcmToken'] as String?,
      status:
          json['status'] != null
              ? UserStatus.fromJson(json['status'] as Map<String, dynamic>)
              : null,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'uid': uid,
      'role': role == AppRole.parent ? 'parent' : 'child',
      'displayName': displayName,
      'email': email,
      'parentId': parentId,
      'childrenIds': childrenIds,
      'deviceId': deviceId,
      'consent': consent,
      'fcmToken': fcmToken,
      'status': status?.toJson(),
    };
  }
}
