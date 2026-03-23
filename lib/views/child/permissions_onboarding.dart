import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/services/permission_service.dart';
import 'package:parental_control_app/services/native_bridge.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart' as flags;
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/modern_button.dart';

class PermissionsOnboarding extends StatefulWidget {
  const PermissionsOnboarding({super.key});

  @override
  State<PermissionsOnboarding> createState() => _PermissionsOnboardingState();
}

class _PermissionsOnboardingState extends State<PermissionsOnboarding> {
  final PermissionService _service = Get.put(PermissionService());
  final NativeBridge _nativeBridge = Get.find<NativeBridge>();
  Map<String, dynamic>? _results;
  bool _loading = false;
  final RxBool _allGranted = false.obs;

  @override
  void initState() {
    super.initState();
    _checkPermissions();
  }

  Future<void> _checkPermissions() async {
    setState(() => _loading = true);

    final detailed = await _service.checkPermissionsDetailed();
    final allGranted = !detailed.containsValue(false);

    _allGranted.value = allGranted;

    setState(() {
      _results = detailed;
      _loading = false;
    });

    if (allGranted) {
      Get.snackbar(
        'Success',
        'All permissions granted!',
        backgroundColor: AppTheme.success,
        colorText: Colors.white,
      );
    }
  }

  Future<void> _request() async {
    setState(() => _loading = true);
    await _service.requestChildPermissions();
    // After requesting, check everything again to update UI
    await _checkPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'Permissions',
            style: TextStyle(color: AppTheme.textPrimary),
          ),
          centerTitle: true,
        ),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppTheme.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppTheme.primaryBlue.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppTheme.primaryBlue),
                    const SizedBox(width: 16),
                    Expanded(
                      child: const Text(
                        'Enable required permissions for monitoring on child device.',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              ModernButton(
                label: 'Request Permissions',
                icon: Icons.security,
                onPressed: _loading ? null : _request,
              ),

              const SizedBox(height: 16),

              ModernButton(
                label: 'Enable Usage Access',
                icon: Icons.data_usage,
                isOutlined: true,
                onPressed: () async {
                  const AndroidIntent intent = AndroidIntent(
                    action: 'android.settings.USAGE_ACCESS_SETTINGS',
                    flags: <int>[flags.Flag.FLAG_ACTIVITY_NEW_TASK],
                  );
                  await intent.launch();
                },
              ),

              const SizedBox(height: 16),

              ModernButton(
                label: 'Open Notification Settings',
                icon: Icons.notifications_active_outlined,
                isOutlined: true,
                onPressed: () async {
                  const AndroidIntent intent = AndroidIntent(
                    action:
                        'android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS',
                    flags: <int>[flags.Flag.FLAG_ACTIVITY_NEW_TASK],
                  );
                  await intent.launch();
                },
              ),

              const SizedBox(height: 16),

              ModernButton(
                label: 'Enable Background Activity',
                icon: Icons.battery_alert,
                isOutlined: true,
                onPressed: () async {
                  const AndroidIntent intent = AndroidIntent(
                    action:
                        'android.settings.IGNORE_BATTERY_OPTIMIZATION_SETTINGS',
                    flags: <int>[flags.Flag.FLAG_ACTIVITY_NEW_TASK],
                  );
                  await intent.launch();
                },
              ),

              const SizedBox(height: 16),

              ModernButton(
                label: 'Enable Uninstall Protection',
                icon: Icons.security_rounded,
                isOutlined: true,
                onPressed: () async {
                  final bool success = await _nativeBridge.requestDeviceAdmin();
                  if (!success) {
                    Get.snackbar(
                      'Error',
                      'Failed to launch Device Admin settings',
                      backgroundColor: AppTheme.error,
                      colorText: Colors.white,
                    );
                  }
                  // Recheck after a delay
                  Future.delayed(const Duration(seconds: 2), _checkPermissions);
                },
              ),

              const SizedBox(height: 24),

              if (_results != null)
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withOpacity(0.05)),
                    ),
                    child: ListView(
                      padding: const EdgeInsets.all(8),
                      children:
                          _results!.entries.map((e) {
                            final bool isGranted = e.value == true;
                            final String permissionName = e.key;

                            return ListTile(
                              leading: Icon(
                                isGranted ? Icons.check_circle : Icons.cancel,
                                color:
                                    isGranted
                                        ? AppTheme.success
                                        : AppTheme.error,
                              ),
                              title: Text(
                                permissionName,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isGranted ? 'Granted' : 'Denied',
                                    style: TextStyle(
                                      color:
                                          isGranted
                                              ? AppTheme.success
                                              : AppTheme.error,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (!isGranted) ...[
                                    const SizedBox(width: 8),
                                    Icon(
                                      Icons.arrow_forward_ios,
                                      size: 16,
                                      color: AppTheme.textMuted,
                                    ),
                                  ],
                                ],
                              ),
                              onTap:
                                  isGranted
                                      ? null
                                      : () async {
                                        // Open appropriate settings for each permission
                                        if (permissionName == 'Usage Access') {
                                          const AndroidIntent
                                          intent = AndroidIntent(
                                            action:
                                                'android.settings.USAGE_ACCESS_SETTINGS',
                                            flags: <int>[
                                              flags.Flag.FLAG_ACTIVITY_NEW_TASK,
                                            ],
                                          );
                                          await intent.launch();
                                        } else if (permissionName ==
                                            'Accessibility') {
                                          const AndroidIntent
                                          intent = AndroidIntent(
                                            action:
                                                'android.settings.ACCESSIBILITY_SETTINGS',
                                            flags: <int>[
                                              flags.Flag.FLAG_ACTIVITY_NEW_TASK,
                                            ],
                                          );
                                          await intent.launch();
                                        } else if (permissionName ==
                                            'Overlay') {
                                          const AndroidIntent
                                          intent = AndroidIntent(
                                            action:
                                                'android.settings.action.MANAGE_OVERLAY_PERMISSION',
                                            flags: <int>[
                                              flags.Flag.FLAG_ACTIVITY_NEW_TASK,
                                            ],
                                          );
                                          await intent.launch();
                                        } else if (permissionName ==
                                            'Notification Listener') {
                                          const AndroidIntent
                                          intent = AndroidIntent(
                                            action:
                                                'android.settings.ACTION_NOTIFICATION_LISTENER_SETTINGS',
                                            flags: <int>[
                                              flags.Flag.FLAG_ACTIVITY_NEW_TASK,
                                            ],
                                          );
                                          await intent.launch();
                                        } else if (permissionName ==
                                            'Uninstall Protection') {
                                          await _nativeBridge
                                              .requestDeviceAdmin();
                                        } else if (permissionName ==
                                                'Location' ||
                                            permissionName == 'Notification' ||
                                            permissionName == 'Phone') {
                                          // For runtime permissions, trigger the bulk request
                                          await _request();
                                        }
                                        // After settings opened, recheck
                                        Future.delayed(
                                          const Duration(seconds: 1),
                                          _checkPermissions,
                                        );
                                      },
                            );
                          }).toList(),
                    ),
                  ),
                ),

              const SizedBox(height: 24),

              ModernButton(
                label: 'Check Permissions',
                icon: Icons.refresh,
                onPressed: _checkPermissions,
              ),

              const SizedBox(height: 16),

              Obx(() {
                return ModernButton(
                  label: 'Continue',
                  icon: Icons.arrow_forward,
                  onPressed: () => Get.offAllNamed('/child/monitoring'),
                  backgroundColor: _allGranted.value ? null : Colors.grey,
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}
