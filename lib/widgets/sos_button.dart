import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/services/sos_service.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class SosButton extends StatelessWidget {
  const SosButton({super.key});

  @override
  Widget build(BuildContext context) {
    final SosService sosService = Get.put(SosService());

    return GestureDetector(
      onLongPress: () {
        sosService.triggerSos();
      },
      child: Container(
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: AppTheme.error,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.error.withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: const Icon(Icons.sos_rounded, color: Colors.white, size: 40),
      ),
    );
  }
}
