import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:parental_control_app/models/child_model.dart';
import 'package:parental_control_app/utils/logger.dart';

class ChildSelectorController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final Rx<ChildModel?> selectedChild = Rx<ChildModel?>(null);
  final RxList<ChildModel> children = <ChildModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString error = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchChildren();
  }

  /// Fetch all linked children for the current parent
  Future<void> fetchChildren() async {
    try {
      isLoading.value = true;
      error.value = '';

      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        error.value = 'Not authenticated';
        return;
      }

      // Get parent's document to find childrenIds
      final parentDoc =
          await _firestore.collection('users').doc(user.uid).get();

      if (!parentDoc.exists) {
        Logger.warning('Parent document not found', tag: 'ChildSelector');
        children.clear();
        return;
      }

      final data = parentDoc.data();
      final childrenIds = data?['childrenIds'] as List<dynamic>?;

      if (childrenIds == null || childrenIds.isEmpty) {
        Logger.info('No children linked yet', tag: 'ChildSelector');
        children.clear();
        return;
      }

      // Fetch each child's data
      final List<ChildModel> childList = [];
      for (final childId in childrenIds) {
        if (childId is String) {
          final childDoc =
              await _firestore.collection('users').doc(childId).get();

          if (childDoc.exists) {
            final childData = childDoc.data()!;
            childList.add(
              ChildModel.fromMap({'uid': childDoc.id, ...childData}),
            );
          }
        }
      }

      children.value = childList;

      // Auto-select first child if none selected
      if (selectedChild.value == null && childList.isNotEmpty) {
        selectChild(childList.first.uid);
      }

      Logger.success(
        'Fetched ${children.length} children',
        tag: 'ChildSelector',
      );
    } catch (e, stack) {
      error.value = 'Failed to fetch children';
      Logger.error(
        'Error fetching children',
        tag: 'ChildSelector',
        error: e,
        stackTrace: stack,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Stream children in real-time
  Stream<List<ChildModel>> streamChildren() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore.collection('users').doc(user.uid).snapshots().asyncMap((
      parentDoc,
    ) async {
      if (!parentDoc.exists) return <ChildModel>[];

      final data = parentDoc.data();
      final childrenIds = data?['childrenIds'] as List<dynamic>?;

      if (childrenIds == null || childrenIds.isEmpty) {
        return <ChildModel>[];
      }

      final List<ChildModel> childList = [];
      for (final childId in childrenIds) {
        if (childId is String) {
          final childDoc =
              await _firestore.collection('users').doc(childId).get();

          if (childDoc.exists) {
            final childData = childDoc.data()!;
            childList.add(
              ChildModel.fromMap({'uid': childDoc.id, ...childData}),
            );
          }
        }
      }

      return childList;
    });
  }

  /// Select a child
  void selectChild(String childUid) {
    final child = children.firstWhereOrNull((c) => c.uid == childUid);
    if (child != null) {
      selectedChild.value = child;
      Logger.info('Selected child: ${child.name}', tag: 'ChildSelector');
    } else {
      Logger.warning('Child not found: $childUid', tag: 'ChildSelector');
    }
  }

  /// Clear selection
  void clearSelection() {
    selectedChild.value = null;
  }

  /// Check if any child is selected
  bool get hasSelectedChild => selectedChild.value != null;

  /// Get selected child UID
  String? get selectedChildUid => selectedChild.value?.uid;

  /// Refresh children list
  @override
  Future<void> refresh() => fetchChildren();
}
