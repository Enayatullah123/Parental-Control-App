import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/controllers/monitoring_controller.dart';
import 'package:parental_control_app/services/auth_service.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/widgets/modern_button.dart';

class ChildMonitoring extends StatelessWidget {
  const ChildMonitoring({super.key});

  @override
  Widget build(BuildContext context) {
    final MonitoringController controller = Get.find<MonitoringController>();
    
    return AnimatedBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text(
            'Monitoring',
            style: TextStyle(color: AppTheme.textPrimary),
          ),
          centerTitle: true,
          actions: <Widget>[
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout_rounded, color: AppTheme.textPrimary),
              onPressed: () async {
                await Get.put<AuthService>(AuthService()).signOut();
                Get.offAllNamed('/login');
              },
            ),
          ],
        ),
        body: Center(
          child: Obx(() {
            final bool isMonitoring = controller.monitoring.value;
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Container(
                  width: 200,
                  height: 200,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isMonitoring 
                        ? AppTheme.success.withOpacity(0.1)
                        : AppTheme.error.withOpacity(0.1),
                    border: Border.all(
                      color: isMonitoring 
                          ? AppTheme.success.withOpacity(0.3)
                          : AppTheme.error.withOpacity(0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (isMonitoring ? AppTheme.success : AppTheme.error).withOpacity(0.2),
                        blurRadius: 30,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    isMonitoring ? Icons.security : Icons.security_update_warning,
                    size: 80,
                    color: isMonitoring ? AppTheme.success : AppTheme.error,
                  ),
                ),
                const SizedBox(height: 40),
                
                Text(
                  isMonitoring ? 'Monitoring is Active' : 'Monitoring is Inactive',
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isMonitoring 
                      ? 'This device is being monitored'
                      : 'Start monitoring to protect this device',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 16,
                  ),
                ),
                
                const SizedBox(height: 48),
                
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    children: [
                      ModernButton(
                        label: isMonitoring ? 'Stop Monitoring' : 'Start Monitoring',
                        icon: isMonitoring ? Icons.stop_circle_outlined : Icons.play_circle_outline,
                        isPrimary: !isMonitoring,
                        isOutlined: isMonitoring,
                        onPressed: isMonitoring ? controller.stop : controller.start,
                      ),
                      
                      const SizedBox(height: 16),
                      
                      ModernButton(
                        label: 'Open Screen Share',
                        icon: Icons.screen_share_outlined,
                        isOutlined: true,
                        onPressed: () => Get.toNamed('/share/child'),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}
