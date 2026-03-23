import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:parental_control_app/services/pin_service.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class ParentSettingsView extends StatefulWidget {
  const ParentSettingsView({super.key});

  @override
  State<ParentSettingsView> createState() => _ParentSettingsViewState();
}

class _ParentSettingsViewState extends State<ParentSettingsView> {
  final PinService _pinService = Get.find<PinService>();
  bool _isPinSet = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkPinStatus();
  }

  Future<void> _checkPinStatus() async {
    final isSet = await _pinService.isPinSet();
    setState(() {
      _isPinSet = isSet;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Parent Settings'),
        backgroundColor: AppTheme.primaryPurple,
      ),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // PIN Management Card
                  Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: const [
                              Icon(Icons.lock, color: AppTheme.primaryPurple),
                              SizedBox(width: 12),
                              Text(
                                'Unlock PIN',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          title: Text(_isPinSet ? 'Change PIN' : 'Set PIN'),
                          subtitle: Text(
                            _isPinSet
                                ? 'Your unlock PIN is currently set'
                                : 'Set a PIN to unlock blocked apps',
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap:
                              () =>
                                  _isPinSet
                                      ? _showChangePinDialog()
                                      : _showSetPinDialog(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Info Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryBlue.withOpacity(0.3),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Row(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: AppTheme.primaryBlue,
                            ),
                            SizedBox(width: 12),
                            Text(
                              'About Unlock PIN',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 12),
                        Text(
                          '• Your child can temporarily unlock blocked apps using this PIN\n'
                          '• Temporary unlock lasts for 10 minutes\n'
                          '• Change your PIN regularly for security\n'
                          '• PIN must be 4-6 digits',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
    );
  }

  void _showSetPinDialog() {
    final pinController = TextEditingController();
    final confirmController = TextEditingController();

    Get.dialog(
      AlertDialog(
        title: const Text('Set Unlock PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Enter PIN (4-6 digits)',
                hintText: '••••',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Confirm PIN',
                hintText: '••••',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final pin = pinController.text.trim();
              final confirm = confirmController.text.trim();

              if (pin.length < 4) {
                Get.snackbar(
                  'Error',
                  'PIN must be at least 4 digits',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              if (pin != confirm) {
                Get.snackbar(
                  'Error',
                  'PINs do not match',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              final success = await _pinService.setParentPin(pin);

              if (success) {
                Get.back();
                Get.snackbar(
                  'Success',
                  'PIN set successfully',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppTheme.success,
                  colorText: Colors.white,
                );
                _checkPinStatus();
              } else {
                Get.snackbar(
                  'Error',
                  'Failed to set PIN',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: const Text('Set PIN'),
          ),
        ],
      ),
    );
  }

  void _showChangePinDialog() {
    final oldPinController = TextEditingController();
    final newPinController = TextEditingController();
    final confirmController = TextEditingController();

    Get.dialog(
      AlertDialog(
        title: const Text('Change Unlock PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: oldPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Current PIN',
                hintText: '••••',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newPinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'New PIN (4-6 digits)',
                hintText: '••••',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Confirm New PIN',
                hintText: '••••',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final oldPin = oldPinController.text.trim();
              final newPin = newPinController.text.trim();
              final confirm = confirmController.text.trim();

              if (newPin.length < 4) {
                Get.snackbar(
                  'Error',
                  'New PIN must be at least 4 digits',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              if (newPin != confirm) {
                Get.snackbar(
                  'Error',
                  'New PINs do not match',
                  snackPosition: SnackPosition.BOTTOM,
                );
                return;
              }

              final success = await _pinService.changePin(oldPin, newPin);

              if (success) {
                Get.back();
                Get.snackbar(
                  'Success',
                  'PIN changed successfully',
                  snackPosition: SnackPosition.BOTTOM,
                  backgroundColor: AppTheme.success,
                  colorText: Colors.white,
                );
              } else {
                Get.snackbar(
                  'Error',
                  'Failed to change PIN. Check your current PIN.',
                  snackPosition: SnackPosition.BOTTOM,
                );
              }
            },
            child: const Text('Change PIN'),
          ),
        ],
      ),
    );
  }
}
