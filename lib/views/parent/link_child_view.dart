import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/controllers/linking_controller.dart';

class LinkChildView extends StatelessWidget {
  const LinkChildView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(LinkingController());

    return Scaffold(
      appBar: AppBar(title: const Text('Link a Child Device')),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.link_rounded,
              size: 80,
              color: AppTheme.primaryPurple,
            ),
            const SizedBox(height: 32),
            const Text(
              'Generate Invite Code',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Share this code with your child to link their device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 48),
            Obx(() {
              if (controller.inviteCode.isEmpty) {
                return ElevatedButton.icon(
                  onPressed:
                      controller.isLoading.value
                          ? null
                          : () => controller.generateInviteCode(),
                  icon:
                      controller.isLoading.value
                          ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                          : const Icon(Icons.refresh),
                  label: Text(
                    controller.isLoading.value
                        ? 'Generating...'
                        : 'Generate Code',
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryBlue,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                );
              }

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: AppTheme.accentGradient,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Text(
                      controller.inviteCode.value,
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 8,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () {
                      Clipboard.setData(
                        ClipboardData(text: controller.inviteCode.value),
                      );
                      Get.snackbar('Copied', 'Code copied to clipboard');
                    },
                    icon: const Icon(Icons.copy),
                    label: const Text('Copy Code'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Code expires in 24 hours',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 24),
                  OutlinedButton(
                    onPressed: () => controller.generateInviteCode(),
                    child: const Text('Generate New Code'),
                  ),
                ],
              );
            }),
            const SizedBox(height: 24),
            Obx(() {
              if (controller.error.isNotEmpty) {
                return Text(
                  controller.error.value,
                  style: const TextStyle(color: AppTheme.error),
                );
              }
              return const SizedBox.shrink();
            }),
          ],
        ),
      ),
    );
  }
}
