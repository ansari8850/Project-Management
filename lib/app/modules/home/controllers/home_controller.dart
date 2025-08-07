import 'package:get/get.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/user_model.dart';
import '../../../data/models/join_request_model.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/services/project_service.dart';
import '../../../data/services/join_request_service.dart';

class HomeController extends GetxController {
  static HomeController get instance => Get.find();

  // Services
  final AuthService _authService = Get.find<AuthService>();
  final ProjectService _projectService = Get.find<ProjectService>();
  final JoinRequestService _joinRequestService = Get.find<JoinRequestService>();

  // Observables
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxList<ProjectModel> allProjects = <ProjectModel>[].obs;
  final RxList<ProjectModel> myProjects = <ProjectModel>[].obs;
  final RxList<ProjectModel> publicProjects = <ProjectModel>[].obs;
  final RxList<JoinRequestModel> pendingRequests = <JoinRequestModel>[].obs;
  final RxMap<String, JoinRequestModel> projectJoinRequests =
      <String, JoinRequestModel>{}.obs;
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;

  // Real-time streams
  Stream<List<ProjectModel>>? _allProjectsStream;
  Stream<List<JoinRequestModel>>? _userRequestsStream;

  @override
  void onInit() {
    super.onInit();
    _initializeData();
  }

  Future<void> _initializeData() async {
    await loadCurrentUser();
    await loadAllData();
  }

  Future<void> loadCurrentUser() async {
    currentUser.value = _authService.userModel;
  }

  Future<void> loadAllData() async {
    isLoading.value = true;
    try {
      await Future.wait([
        loadAllProjects(),
        loadMyProjects(),
        loadPublicProjects(),
        loadPendingRequests(),
      ]);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadAllProjects() async {
    try {
      final user = currentUser.value;
      if (user == null) return;

      final projects = await _projectService.getPublicProjects();
      allProjects.assignAll(projects);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load projects: $e');
    }
  }

  Future<void> loadMyProjects() async {
    try {
      final user = currentUser.value;
      if (user == null) return;

      final projects = await _projectService.getUserProjects();
      myProjects.assignAll(projects);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load your projects: $e');
    }
  }

  Future<void> loadPublicProjects() async {
    try {
      final projects = await _projectService.getPublicProjects();
      publicProjects.assignAll(projects);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load public projects: $e');
    }
  }

  Future<void> loadPendingRequests() async {
    try {
      final user = currentUser.value;
      if (user == null) return;

      final requests = await _joinRequestService.getUserJoinRequests();
      pendingRequests.assignAll(requests);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load pending requests: $e');
    }
  }

  Future<void> sendJoinRequest(String projectId, String message) async {
    try {
      final user = currentUser.value;
      if (user == null) {
        Get.snackbar('Error', 'Please login to send join requests');
        return;
      }

      // Find project owner
      final projectDoc = await FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .get();
      final toUserId = projectDoc.data()?['createdBy'];

      await FirebaseFirestore.instance.collection('join_requests').add({
        'projectId': projectId,
        'fromUserId': user.uid,
        'toUserId': toUserId,
        'message': message,
        'status': 'pending',
        'createdAt': FieldValue.serverTimestamp(),
      });

      Get.snackbar('Success', 'Join request sent successfully');
      await loadPendingRequests();
    } catch (e) {
      Get.snackbar('Error', 'Failed to send join request: $e');
    }
  }

  Future<List<Map<String, dynamic>>> fetchIncomingJoinRequests() async {
    final user = currentUser.value;
    if (user == null) return [];
    final snapshot = await FirebaseFirestore.instance
        .collection('join_requests')
        .where('toUserId', isEqualTo: user.uid)
        .where('status', isEqualTo: 'pending')
        .get();
    // Add requestId to each map for later use
    return snapshot.docs.map((doc) {
      final data = doc.data();
      data['requestId'] = doc.id;
      return data;
    }).toList();
  }

  Future<void> approveJoinRequest(
    String requestId,
    String projectId,
    String fromUserId,
  ) async {
    await FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .update({
          'members': FieldValue.arrayUnion([fromUserId]),
        });
    await FirebaseFirestore.instance
        .collection('join_requests')
        .doc(requestId)
        .update({'status': 'accepted'});
    await loadAllData();
  }

  Future<void> rejectJoinRequest(String requestId) async {
    await FirebaseFirestore.instance
        .collection('join_requests')
        .doc(requestId)
        .update({'status': 'rejected'});
    await loadAllData();
  }

  Future<void> refreshDashboard() async {
    await loadAllData();
  }

  Future<void> updateSearchQuery(String query) async {
    searchQuery.value = query;
    // Filter logic can be added here if needed
  }

  bool isProjectMember(ProjectModel project) {
    final user = currentUser.value;
    if (user == null) return false;
    return project.isMember(user.uid);
  }

  bool canSendJoinRequest(ProjectModel project) {
    final user = currentUser.value;
    if (user == null) return false;
    return !project.isMember(user.uid);
  }

  bool hasPendingRequest(String projectId) {
    return pendingRequests.any(
      (request) =>
          request.projectId == projectId &&
          request.status == JoinRequestStatus.pending,
    );
  }

  Future<void> fetchAllProjectsFromFirebase() async {
    // Fetch all projects from Firestore
    final snapshot = await FirebaseFirestore.instance
        .collection('projects')
        .get();

    allProjects.value = snapshot.docs
        .map((doc) => ProjectModel.fromFirestore(doc))
        .toList();
  }

  // Filter public projects not joined by current user
  List<ProjectModel> get discoverableProjects {
    final user = currentUser.value;
    if (user == null) return [];
    return allProjects
        .where((p) => p.isPublic && !(p.members?.contains(user.uid) ?? false))
        .toList();
  }
}
