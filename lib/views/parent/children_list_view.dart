import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/theme/app_theme.dart';

class ChildrenListView extends StatelessWidget {
  const ChildrenListView({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(title: const Text('My Children')),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance
                .collection('users')
                .doc(user?.uid)
                .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data() as Map<String, dynamic>?;
          final childrenIds =
              (data?['childrenIds'] as List?)?.cast<String>() ?? [];

          if (childrenIds.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.family_restroom,
                    size: 80,
                    color: AppTheme.textMuted.withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'No children linked yet',
                    style: TextStyle(color: AppTheme.textMuted, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Link a child device to get started',
                    style: TextStyle(color: AppTheme.textMuted),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: childrenIds.length,
            itemBuilder: (context, index) {
              final childId = childrenIds[index];

              return StreamBuilder<DocumentSnapshot>(
                stream:
                    FirebaseFirestore.instance
                        .collection('users')
                        .doc(childId)
                        .snapshots(),
                builder: (context, childSnapshot) {
                  if (!childSnapshot.hasData) {
                    return const Card(
                      child: ListTile(
                        leading: CircularProgressIndicator(),
                        title: Text('Loading...'),
                      ),
                    );
                  }

                  final childData =
                      childSnapshot.data!.data() as Map<String, dynamic>?;
                  final displayName =
                      childData?['displayName'] ?? 'Child ${index + 1}';
                  final email = childData?['email'] ?? '';
                  final status = childData?['status'] as Map?;
                  final lastSeen = status?['lastSeen'] as int?;
                  final isOnline =
                      lastSeen != null &&
                      (DateTime.now().millisecondsSinceEpoch - lastSeen) <
                          300000; // 5 min

                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Stack(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppTheme.primaryPurple.withValues(
                              alpha: 0.2,
                            ),
                            child: Text(
                              displayName[0].toUpperCase(),
                              style: const TextStyle(
                                color: AppTheme.primaryPurple,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color:
                                    isOnline
                                        ? AppTheme.success
                                        : AppTheme.textMuted,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppTheme.cardBg,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      title: Text(
                        displayName,
                        style: AppTheme.darkTheme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        email,
                        style: const TextStyle(color: AppTheme.textSecondary),
                      ),
                      trailing: Icon(
                        Icons.chevron_right,
                        color: AppTheme.textMuted,
                      ),
                      onTap: () {
                        // Navigate to child details
                        Get.toNamed(
                          '/parent/child-details',
                          arguments: childId,
                        );
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
