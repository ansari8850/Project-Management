import 'package:get/get.dart';
import '../controllers/discover_projects_controller.dart';

class DiscoverProjectsBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<DiscoverProjectsController>(() => DiscoverProjectsController());
  }
}
