import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:parental_control_app/bindings/auth_binding.dart';
import 'package:parental_control_app/middlewares/auth_middleware.dart';
import 'package:parental_control_app/views/auth/login_screen.dart';
import 'package:parental_control_app/views/auth/signup_screen.dart';
import 'package:parental_control_app/views/auth/role_selection_screen.dart';
import 'package:parental_control_app/bindings/parent_binding.dart';
import 'package:parental_control_app/bindings/child_binding.dart';
import 'package:parental_control_app/views/parent/parent_home.dart';
import 'package:parental_control_app/views/parent/link_child_view.dart';
import 'package:parental_control_app/views/parent/parent_settings_view.dart';
import 'package:parental_control_app/views/child/child_setup.dart';
import 'package:parental_control_app/views/child/enter_code_view.dart';
import 'package:parental_control_app/bindings/monitoring_binding.dart';

import 'package:parental_control_app/views/child/child_dashboard_view.dart';
import 'package:parental_control_app/views/child/permissions_onboarding.dart';
import 'package:parental_control_app/views/parent/children_list.dart';
import 'package:parental_control_app/views/parent/child_detail.dart';
import 'package:parental_control_app/views/screen_sharing/child_screen.dart';
import 'package:parental_control_app/views/screen_sharing/parent_screen.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void>.delayed(const Duration(milliseconds: 100)).then((_) async {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        Get.offAllNamed(Routes.login);
        return;
      }
      try {
        final doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get(const GetOptions(source: Source.serverAndCache));
        final data = doc.data() ?? <String, dynamic>{};
        final String? role = data['role'] as String?;
        if (role == 'parent') {
          Get.offAllNamed(Routes.parentHome);
        } else if (role == 'child') {
          final String? parentId = data['parentId'] as String?;
          if (parentId != null && parentId.isNotEmpty) {
            Get.offAllNamed(Routes.childMonitoring);
          } else {
            Get.offAllNamed(Routes.childLink);
          }
        } else {
          Get.offAllNamed(Routes.role);
        }
      } catch (_) {
        Get.offAllNamed(Routes.role);
      }
    });
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

class Routes {
  static const String splash = '/';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String role = '/role';
  static const String parentHome = '/parent/home';
  static const String parentLinkChild = '/parent/link';
  static const String parentSettings = '/parent/settings';
  static const String childLink = '/child/link';
  static const String childSetup = '/child/setup';
  static const String childPermissions = '/child/permissions';
  static const String childMonitoring = '/child/monitoring';
  static const String parentChildren = '/parent/children';
  static const String parentChildDetail = '/parent/child';
  static const String shareChild = '/share/child';
  static const String shareParent = '/share/parent';
}

final List<GetPage<dynamic>> appPages = <GetPage<dynamic>>[
  GetPage(name: Routes.splash, page: () => const SplashScreen()),
  GetPage(
    name: Routes.login,
    page: () => const LoginScreen(),
    binding: AuthBinding(),
  ),
  GetPage(
    name: Routes.signup,
    page: () => const SignUpScreen(),
    binding: AuthBinding(),
  ),
  GetPage(
    name: Routes.role,
    page: () => const RoleSelectionScreen(),
    binding: AuthBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware()],
  ),
  GetPage(
    name: Routes.parentHome,
    page: () => const ParentHome(),
    binding: ParentBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
  GetPage(
    name: Routes.parentLinkChild,
    page: () => const LinkChildView(),
    binding: ParentBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
  GetPage(
    name: Routes.parentSettings,
    page: () => const ParentSettingsView(),
    binding: ParentBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
  GetPage(
    name: Routes.parentChildren,
    page: () => const ChildrenListScreen(),
    binding: ParentBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
  GetPage(
    name: Routes.parentChildDetail,
    page: () => const ChildDetailScreen(),
    binding: ParentBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
  GetPage(
    name: Routes.childLink,
    page: () => const EnterCodeView(),
    binding: ChildBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'child')],
  ),
  GetPage(
    name: Routes.childSetup,
    page: () => const ChildSetup(),
    binding: ChildBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'child')],
  ),
  GetPage(
    name: Routes.childPermissions,
    page: () => const PermissionsOnboarding(),
    binding: ChildBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'child')],
  ),
  GetPage(
    name: Routes.childMonitoring,
    page: () => const ChildDashboardView(),
    binding: MonitoringBinding(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'child')],
  ),
  GetPage(
    name: Routes.shareChild,
    page: () => ChildScreenShare(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'child')],
  ),
  GetPage(
    name: Routes.shareParent,
    page: () => ParentScreen(),
    middlewares: <GetMiddleware>[AuthMiddleware(requiredRole: 'parent')],
  ),
];
