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
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;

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

      final projects = await _joinRequestService.getPublicProjects();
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
      final projects = await _joinRequestService.getPublicProjects();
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

      await _joinRequestService.sendJoinRequest(
        projectId: projectId,
        message: message,
      );

      Get.snackbar('Success', 'Join request sent successfully');
      await loadPendingRequests();
    } catch (e) {
      Get.snackbar('Error', 'Failed to send join request: $e');
    }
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
}
