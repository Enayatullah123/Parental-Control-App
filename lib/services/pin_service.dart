import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import 'package:get/get.dart';
import 'package:parental_control_app/utils/logger.dart';

class PinService extends GetxService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Hash PIN for secure storage
  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Set unlock PIN for parent
  Future<bool> setParentPin(String pin) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final hashedPin = _hashPin(pin);

      await _firestore.collection('users').doc(user.uid).set({
        'settings': {
          'unlockPin': hashedPin,
          'pinSetAt': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      Logger.success('PIN set successfully', tag: 'PinService');
      return true;
    } catch (e, stack) {
      Logger.error(
        'Error setting PIN',
        tag: 'PinService',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  /// Change existing PIN
  Future<bool> changePin(String oldPin, String newPin) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      // Verify old PIN first
      final isValid = await validatePin(oldPin);
      if (!isValid) {
        Logger.warning('Old PIN is incorrect', tag: 'PinService');
        return false;
      }

      final hashedPin = _hashPin(newPin);

      await _firestore.collection('users').doc(user.uid).set({
        'settings': {
          'unlockPin': hashedPin,
          'pinLastChanged': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));

      Logger.success('PIN changed successfully', tag: 'PinService');
      return true;
    } catch (e, stack) {
      Logger.error(
        'Error changing PIN',
        tag: 'PinService',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  /// Validate entered PIN against stored PIN
  Future<bool> validatePin(String enteredPin) async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();

      if (data == null) return false;

      final settings = data['settings'] as Map<String, dynamic>?;
      final storedHashedPin = settings?['unlockPin'] as String?;

      if (storedHashedPin == null) {
        Logger.warning('No PIN set for user', tag: 'PinService');
        return false;
      }

      final enteredHashedPin = _hashPin(enteredPin);
      return storedHashedPin == enteredHashedPin;
    } catch (e, stack) {
      Logger.error(
        'Error validating PIN',
        tag: 'PinService',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  /// Validate PIN for child's parent
  Future<bool> validateParentPin(String childUid, String enteredPin) async {
    try {
      // Get parent ID from child document
      final childDoc = await _firestore.collection('users').doc(childUid).get();
      final childData = childDoc.data();

      if (childData == null) return false;

      final parentId = childData['parentId'] as String?;
      if (parentId == null) {
        Logger.warning('Child has no parent linked', tag: 'PinService');
        return false;
      }

      // Get parent's PIN
      final parentDoc =
          await _firestore.collection('users').doc(parentId).get();
      final parentData = parentDoc.data();

      if (parentData == null) return false;

      final settings = parentData['settings'] as Map<String, dynamic>?;
      final storedHashedPin = settings?['unlockPin'] as String?;

      if (storedHashedPin == null) {
        Logger.warning('Parent has no PIN set', tag: 'PinService');
        return false;
      }

      final enteredHashedPin = _hashPin(enteredPin);
      final isValid = storedHashedPin == enteredHashedPin;

      Logger.log(
        'Parent PIN validation: ${isValid ? "success" : "failed"}',
        tag: 'PinService',
      );

      return isValid;
    } catch (e, stack) {
      Logger.error(
        'Error validating parent PIN',
        tag: 'PinService',
        error: e,
        stackTrace: stack,
      );
      return false;
    }
  }

  /// Check if PIN is set
  Future<bool> isPinSet() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return false;

      final doc = await _firestore.collection('users').doc(user.uid).get();
      final data = doc.data();

      if (data == null) return false;

      final settings = data['settings'] as Map<String, dynamic>?;
      return settings?['unlockPin'] != null;
    } catch (e) {
      return false;
    }
  }
}
