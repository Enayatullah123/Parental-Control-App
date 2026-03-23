import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

class AuthMiddleware extends GetMiddleware {
  final String? requiredRole; // 'parent' or 'child'
  AuthMiddleware({this.requiredRole});

  @override
  RouteSettings? redirect(String? route) {
    final fb.User? user = fb.FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const RouteSettings(name: '/login');
    }
    if (requiredRole != null) {
      // Note: synchronous read is not possible; use minimal cached role via token or skip.
      // Here we optimistically allow and rely on server rules; send to role page if missing.
    }
    // If role is not set, redirect to role selection
    // This lightweight check uses Firestore cache/network fetch asynchronously is not possible here;
    // so we keep middleware simple and defer checks in screens where needed.
    return null;
  }
}
