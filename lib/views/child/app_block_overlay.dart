import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/services/pin_service.dart';
import 'package:parental_control_app/theme/app_theme.dart';
import 'package:parental_control_app/utils/logger.dart';

class AppBlockOverlay extends StatefulWidget {
  final String packageName;
  final String appName;

  const AppBlockOverlay({
    super.key,
    required this.packageName,
    required this.appName,
  });

  @override
  State<AppBlockOverlay> createState() => _AppBlockOverlayState();
}

class _AppBlockOverlayState extends State<AppBlockOverlay> {
  final TextEditingController _pinController = TextEditingController();
  final PinService _pinService = Get.find<PinService>();
  bool _isLoading = false;
  String? _error;
  int _attempts = 0;

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async => false, // Prevent back button
      child: Scaffold(
        backgroundColor: AppTheme.darkBg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Blocked Icon
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: AppTheme.error.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.block,
                    size: 80,
                    color: AppTheme.error,
                  ),
                ),

                const SizedBox(height: 32),

                // App Name
                Text(
                  widget.appName,
                  style: const TextStyle(
                    color: AppTheme.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),

                const SizedBox(height: 16),

                // Block Message
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppTheme.cardBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppTheme.error.withOpacity(0.3)),
                  ),
                  child: Column(
                    children: const [
                      Icon(Icons.info_outline, color: AppTheme.error, size: 32),
                      SizedBox(height: 12),
                      Text(
                        'This app is blocked by your parent',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Ask your parent for the unlock PIN',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 14,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 32),

                // PIN Input
                TextField(
                  controller: _pinController,
                  keyboardType: TextInputType.number,
                  obscureText: true,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 8,
                    color: AppTheme.textPrimary,
                  ),
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    hintText: '••••••',
                    hintStyle: const TextStyle(color: AppTheme.textMuted),
                    filled: true,
                    fillColor: AppTheme.cardBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryPurple,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppTheme.primaryBlue,
                        width: 2,
                      ),
                    ),
                    errorText: _error,
                  ),
                ),

                const SizedBox(height: 24),

                // Unlock Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _validateAndUnlock,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryBlue,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child:
                        _isLoading
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Text(
                              'Unlock',
                              style: TextStyle(fontSize: 18),
                            ),
                  ),
                ),

                const SizedBox(height: 16),

                // Cancel Button
                TextButton(
                  onPressed: () {
                    SystemNavigator.pop(); // Close the app
                  },
                  child: const Text(
                    'Close App',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                ),

                if (_attempts > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Text(
                      'Failed attempts: $_attempts/3',
                      style: TextStyle(
                        color:
                            _attempts >= 3
                                ? AppTheme.error
                                : AppTheme.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _validateAndUnlock() async {
    final pin = _pinController.text.trim();

    if (pin.length < 4) {
      setState(() {
        _error = 'PIN must be at least 4 digits';
      });
      return;
    }

    if (_attempts >= 3) {
      setState(() {
        _error = 'Too many attempts. Please close the app.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        setState(() {
          _error = 'Not authenticated';
          _isLoading = false;
        });
        return;
      }

      final isValid = await _pinService.validateParentPin(user.uid, pin);

      if (isValid) {
        Logger.success(
          'PIN validated, granting temporary access',
          tag: 'AppBlockOverlay',
        );

        // Close overlay and allow app to open
        Get.back(result: true);

        // TODO: Set temporary unlock in AppBlockingService (10 minutes)
      } else {
        setState(() {
          _attempts++;
          _error = 'Incorrect PIN';
          _pinController.clear();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error validating PIN';
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }
}
