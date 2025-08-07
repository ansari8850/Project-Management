import 'package:get/get.dart';
import 'app_routes.dart';
import '../modules/auth/bindings/auth_binding.dart';
import '../modules/auth/views/login_view.dart';
import '../modules/auth/views/signup_view.dart';
import '../modules/splash/bindings/splash_binding.dart';
import '../modules/splash/views/splash_view.dart';
import '../modules/main/bindings/main_binding.dart';
import '../modules/main/views/main_view.dart';
import '../modules/profile/bindings/profile_binding.dart';
import '../modules/profile/views/profile_setup_view.dart';
import '../modules/projects/views/create_project_view.dart';
import '../modules/projects/views/project_details_view.dart';
import '../modules/projects/views/discover_projects_view.dart';
import '../modules/projects/controllers/create_project_controller.dart';
import '../modules/projects/controllers/project_details_controller.dart';
import '../modules/projects/controllers/discover_projects_controller.dart';
import '../modules/tasks/views/create_task_view.dart';
import '../modules/tasks/controllers/create_task_controller.dart';
import '../modules/home/views/join_projects_view.dart';
import '../modules/projects/bindings/create_project_binding.dart';
import '../modules/projects/bindings/discover_projects_binding.dart';

class AppPages {
  static final routes = [
    // Splash
    GetPage(
      name: AppRoutes.splash,
      page: () => const SplashView(),
      binding: SplashBinding(),
    ),
    // Auth
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.signup,
      page: () => const SignupView(),
      binding: AuthBinding(),
    ),
    // Main
    GetPage(
      name: AppRoutes.main,
      page: () => const MainView(),
      binding: MainBinding(),
    ),
    // Profile Setup
    GetPage(
      name: AppRoutes.profileSetup,
      page: () => const ProfileSetupView(),
      binding: ProfileBinding(),
    ),
    // Projects
    GetPage(
      name: AppRoutes.createProject,
      page: () => const CreateProjectView(),
      binding: CreateProjectBinding(),
    ),
    GetPage(
      name: AppRoutes.projectDetails,
      page: () => const ProjectDetailsView(),
      binding: BindingsBuilder(() => Get.put(ProjectDetailsController())),
    ),
    GetPage(
      name: AppRoutes.discoverProjects,
      page: () => const DiscoverProjectsView(),
      binding: DiscoverProjectsBinding(),
    ),
    GetPage(name: AppRoutes.joinProjects, page: () => const JoinProjectsView()),
    // Tasks
    GetPage(
      name: AppRoutes.createTask,
      page: () => const CreateTaskView(),
      binding: BindingsBuilder(() => Get.put(CreateTaskController())),
    ),
    // ...add other routes as needed...
  ];
}
