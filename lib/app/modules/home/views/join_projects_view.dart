import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controllers/home_controller.dart';
import '../../../core/constants/app_colors.dart';
import '../../../data/models/project_model.dart';

class JoinProjectsView extends StatefulWidget {
  const JoinProjectsView({super.key});

  @override
  State<JoinProjectsView> createState() => _JoinProjectsViewState();
}

class _JoinProjectsViewState extends State<JoinProjectsView> {
  final HomeController controller = Get.find<HomeController>();

  @override
  void initState() {
    super.initState();
    // Fetch all projects from Firebase (not just user's)
    controller.fetchAllProjectsFromFirebase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Join Projects')),
      body: Obx(() {
        final projects = controller.discoverableProjects;
        if (projects.isEmpty) {
          return Center(child: Text('No projects available to join.'));
        }
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: projects.length,
          itemBuilder: (context, index) {
            final project = projects[index];
            final hasPending = controller.hasPendingRequest(project.id);
            final isMember = controller.myProjects.any(
              (p) => p.id == project.id,
            );

            return Card(
              margin: const EdgeInsets.only(bottom: 16),
              child: ListTile(
                title: Text(project.name),
                subtitle: Text(project.description),
                trailing: isMember
                    ? const Chip(label: Text('Joined'))
                    : hasPending
                    ? const Chip(label: Text('Pending'))
                    : ElevatedButton(
                        onPressed: () =>
                            _showJoinProjectDialog(context, project),
                        child: const Text('Join'),
                      ),
              ),
            );
          },
        );
      }),
    );
  }

  void _showJoinProjectDialog(BuildContext context, ProjectModel project) {
    final messageController = TextEditingController();

    Get.dialog(
      AlertDialog(
        title: Text('Join ${project.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Send a request to join this project'),
            const SizedBox(height: 16),
            TextField(
              controller: messageController,
              decoration: const InputDecoration(
                labelText: 'Message (optional)',
                hintText: 'Tell them why you want to join...',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              controller.sendJoinRequest(
                project.id,
                messageController.text.trim(),
              );
              Get.back();
            },
            child: const Text('Send Request'),
          ),
        ],
      ),
    );
  }
}
