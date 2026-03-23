import 'dart:typed_data';

class InstalledAppModel {
  final String appName;
  final String packageName;
  final Uint8List? icon;
  bool isBlocked;

  InstalledAppModel({
    required this.appName,
    required this.packageName,
    this.icon,
    this.isBlocked = false,
  });

  factory InstalledAppModel.fromMap(Map<String, dynamic> map) {
    return InstalledAppModel(
      appName: map['appName'] ?? '',
      packageName: map['packageName'] ?? '',
      icon:
          map['icon'] != null
              ? Uint8List.fromList(List<int>.from(map['icon']))
              : null,
      isBlocked: map['isBlocked'] ?? false,
    );
  }

  InstalledAppModel copyWith({
    String? appName,
    String? packageName,
    Uint8List? icon,
    bool? isBlocked,
  }) {
    return InstalledAppModel(
      appName: appName ?? this.appName,
      packageName: packageName ?? this.packageName,
      icon: icon ?? this.icon,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'appName': appName,
      'packageName': packageName,
      // Icon is usually not stored in DB, but if needed, convert to base64 or similar
      'isBlocked': isBlocked,
    };
  }
}
