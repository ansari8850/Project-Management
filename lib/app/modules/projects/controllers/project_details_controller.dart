import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../data/services/project_service.dart';
import '../../../data/services/task_service.dart';
import '../../../data/services/join_request_service.dart';
import '../../../data/services/auth_service.dart';
import '../../../data/models/project_model.dart';
import '../../../data/models/task_model.dart';
import '../../../data/models/join_request_model.dart';
import '../../../data/models/user_model.dart';
import '../../../core/utils/helpers.dart';
import '../../../routes/app_routes.dart';

class ProjectDetailsController extends GetxController {
  static ProjectDetailsController get instance => Get.find();

  // Services
  final ProjectService _projectService = ProjectService.instance;
  final TaskService _taskService = TaskService.instance;
  final JoinRequestService _joinRequestService = JoinRequestService.instance;
  final AuthService _authService = AuthService.instance;

  // Observable variables
  final RxBool isLoading = false.obs;
  final RxBool isTasksLoading = false.obs;
  final RxBool isJoinRequestsLoading = false.obs;
  final Rxn<ProjectModel> project = Rxn<ProjectModel>();
  final RxList<TaskModel> tasks = <TaskModel>[].obs;
  final RxList<JoinRequestModel> joinRequests = <JoinRequestModel>[].obs;
  final RxString selectedTaskFilter = 'all'.obs;
  final RxString error = ''.obs;

  // Stream subscriptions
  StreamSubscription<List<TaskModel>>? _tasksSubscription;
  StreamSubscription<List<JoinRequestModel>>? _joinRequestsSubscription;

  // Project ID
  String? projectId;

  // Filter options
  final List<String> taskFilterOptions = [
    'all',
    'todo',
    'in_progress',
    'completed',
  ];

  // Get current user
  UserModel? get currentUser => _authService.userModel;

  @override
  void onInit() {
    super.onInit();
    projectId = Get.arguments as String?;
    if (projectId != null && projectId!.isNotEmpty) {
      _initializeController();
    } else {
      error.value = 'Invalid project ID';
      Helpers.showSnackbar(
        message: 'Invalid project ID provided',
        isError: true,
      );
      Get.back();
    }
  }

  @override
  void onClose() {
    _tasksSubscription?.cancel();
    _joinRequestsSubscription?.cancel();
    super.onClose();
  }

  /// Initialize controller
  Future<void> _initializeController() async {
    try {
      await _loadProjectDetails();
    } catch (e) {
      error.value = e.toString();
      Helpers.showSnackbar(
        message: 'Failed to initialize project details: $e',
        isError: true,
      );
    }
  }

  /// Load project details
  Future<void> _loadProjectDetails() async {
    try {
      isLoading.value = true;
      error.value = '';

      if (projectId == null || projectId!.isEmpty) {
        throw Exception('Project ID is required');
      }

      // Load project
      final projectData = await _projectService.getProject(projectId!);
      if (projectData == null) {
        throw Exception('Project not found');
      }

      project.value = projectData;

      // Check if user has access
      final userId = currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      if (!projectData.isMember(userId)) {
        throw Exception('You do not have access to this project');
      }

      // Load tasks with real-time updates
      _loadTasks();

      // Load join requests if user is manager
      if (projectData.isManager(userId)) {
        _loadJoinRequests();
      }
    } catch (e) {
      error.value = e.toString();
      Helpers.showSnackbar(
        message: 'Failed to load project: $e',
        isError: true,
      );
      Get.back();
    } finally {
      isLoading.value = false;
    }
  }

  /// Load tasks with real-time updates
  void _loadTasks() {
    try {
      if (projectId == null || projectId!.isEmpty) {
        throw Exception('Project ID is required for loading tasks');
      }

      isTasksLoading.value = true;
      
      _tasksSubscription?.cancel(); // Cancel existing subscription
      _tasksSubscription = _taskService
          .getProjectTasksStream(projectId!)
          .listen(
            (taskList) {
              tasks.assignAll(taskList);
              isTasksLoading.value = false;
            },
            onError: (error) {
              Helpers.showSnackbar(
                message: 'Error loading tasks: $error',
                isError: true,
              );
              isTasksLoading.value = false;
            },
          );
    } catch (e) {
      isTasksLoading.value = false;
      Helpers.showSnackbar(
        message: 'Failed to setup tasks stream: $e',
        isError: true,
      );
    }
  }

  /// Load join requests with real-time updates
  void _loadJoinRequests() {
    try {
      if (projectId == null || projectId!.isEmpty) {
        throw Exception('Project ID is required for loading join requests');
      }

      isJoinRequestsLoading.value = true;
      
      _joinRequestsSubscription?.cancel(); // Cancel existing subscription
      _joinRequestsSubscription = _joinRequestService
          .getProjectJoinRequestsStream(projectId!)
          .listen(
            (requests) {
              joinRequests.assignAll(requests);
              isJoinRequestsLoading.value = false;
            },
            onError: (error) {
              Helpers.showSnackbar(
                message: 'Error loading join requests: $error',
                isError: true,
              );
              isJoinRequestsLoading.value = false;
            },
          );
    } catch (e) {
      isJoinRequestsLoading.value = false;
      Helpers.showSnackbar(
        message: 'Failed to setup join requests stream: $e',
        isError: true,
      );
    }
  }

  /// Fetch join requests manually
  Future<void> fetchJoinRequests() async {
    try {
      if (projectId == null || projectId!.isEmpty) {
        throw Exception('Project ID is required');
      }

      isJoinRequestsLoading.value = true;
      final requests = await _joinRequestService.getProjectJoinRequests(projectId!);
      joinRequests.assignAll(requests);
    } catch (e) {
      Helpers.showSnackbar(
        message: 'Failed to fetch join requests: $e',
        isError: true,
      );
    } finally {
      isJoinRequestsLoading.value = false;
    }
  }

  /// Get filtered tasks based on selected filter
  List<TaskModel> get filteredTasks {
    try {
      switch (selectedTaskFilter.value) {
        case 'todo':
          return tasks.where((task) => task.status == TaskStatus.todo).toList();
        case 'in_progress':
          return tasks
              .where((task) => task.status == TaskStatus.inProgress)
              .toList();
        case 'completed':
          return tasks
              .where((task) => task.status == TaskStatus.completed)
              .toList();
        default:
          return tasks.toList();
      }
    } catch (e) {
      return [];
    }
  }

  /// Get pending join requests
  List<JoinRequestModel> get pendingJoinRequests {
    return joinRequests.where((request) => request.isPending).toList();
  }

  /// Change task filter
  void changeTaskFilter(String filter) {
    if (taskFilterOptions.contains(filter)) {
      selectedTaskFilter.value = filter;
    }
  }

  /// Navigate to create task
  void createTask() {
    try {
      if (projectId == null || projectId!.isEmpty) {
        Helpers.showSnackbar(
          message: 'Project not loaded yet. Please try again.',
          isError: true,
        );
        return;
      }

      final currentProject = project.value;
      if (currentProject == null) {
        Helpers.showSnackbar(
          message: 'Project data not available. Please refresh and try again.',
          isError: true,
        );
        return;
      }

      Get.toNamed(
        AppRoutes.createTask,
        arguments: {
          'projectId': projectId,
          'project': currentProject,
        },
      );