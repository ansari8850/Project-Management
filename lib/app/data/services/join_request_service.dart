import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:get/get.dart';
import '../models/join_request_model.dart';
import '../models/user_model.dart';
import '../models/project_model.dart';
import 'auth_service.dart';

class JoinRequestService extends GetxService {
  static JoinRequestService get instance => Get.find();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final AuthService _authService = AuthService.instance;

  // Collections
  static const String _joinRequestsCollection = 'join_requests';
  static const String _usersCollection = 'users';
  static const String _projectsCollection = 'projects';

  /// Create a new join request
  Future<String> createJoinRequest({
    required String projectId,
    required String toUserId,
    required String message,
    String? projectName,
  }) async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Check if request already exists
      final existingRequest = await _firestore
          .collection(_joinRequestsCollection)
          .where('projectId', isEqualTo: projectId)
          .where('fromUserId', isEqualTo: currentUser.uid)
          .where('toUserId', isEqualTo: toUserId)
          .where('status', isEqualTo: 'pending')
          .get();

      if (existingRequest.docs.isNotEmpty) {
        throw Exception('Join request already exists for this project');
      }

      final joinRequest = JoinRequestModel(
        id: '', // Will be set by Firestore
        projectId: projectId,
        fromUserId: currentUser.uid,
        toUserId: toUserId,
        message: message,
        status: JoinRequestStatus.pending,
        requestedAt: DateTime.now(),
        userName: currentUser.companyName,
        userEmail: currentUser.email,
        projectName: projectName,
      );

      final docRef = await _firestore
          .collection(_joinRequestsCollection)
          .add(joinRequest.toFirestore());

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create join request: ${e.toString()}');
    }
  }

  /// Get join requests for a specific project
  Future<List<JoinRequestModel>> getProjectJoinRequests(
    String projectId,
  ) async {
    try {
      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('projectId', isEqualTo: projectId)
          .orderBy('requestedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => JoinRequestModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get project join requests: ${e.toString()}');
    }
  }

  /// Get join requests stream for a specific project
  Stream<List<JoinRequestModel>> getProjectJoinRequestsStream(
    String projectId,
  ) {
    try {
      return _firestore
          .collection(_joinRequestsCollection)
          .where('projectId', isEqualTo: projectId)
          .orderBy('requestedAt', descending: true)
          .snapshots()
          .map(
            (snapshot) => snapshot.docs
                .map((doc) => JoinRequestModel.fromFirestore(doc))
                .toList(),
          );
    } catch (e) {
      throw Exception(
        'Failed to get project join requests stream: ${e.toString()}',
      );
    }
  }

  /// Get join requests sent by current user
  Future<List<JoinRequestModel>> getSentJoinRequests() async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('fromUserId', isEqualTo: currentUser.uid)
          .orderBy('requestedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => JoinRequestModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get sent join requests: ${e.toString()}');
    }
  }

  /// Get join requests received by current user
  Future<List<JoinRequestModel>> getReceivedJoinRequests() async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('toUserId', isEqualTo: currentUser.uid)
          .orderBy('requestedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => JoinRequestModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get received join requests: ${e.toString()}');
    }
  }

  /// Get pending join requests for current user's projects
  Future<List<JoinRequestModel>> getPendingJoinRequestsForUserProjects() async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('toUserId', isEqualTo: currentUser.uid)
          .where('status', isEqualTo: 'pending')
          .orderBy('requestedAt', descending: true)
          .get();

      return querySnapshot.docs
          .map((doc) => JoinRequestModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      throw Exception('Failed to get pending join requests: ${e.toString()}');
    }
  }

  /// Update join request status
  Future<void> updateJoinRequestStatus(String requestId, String status) async {
    try {
      final updateData = {'status': status, 'respondedAt': Timestamp.now()};

      await _firestore
          .collection(_joinRequestsCollection)
          .doc(requestId)
          .update(updateData);
    } catch (e) {
      throw Exception('Failed to update join request status: ${e.toString()}');
    }
  }

  /// Accept join request and add user to project
  Future<void> acceptJoinRequest(JoinRequestModel request) async {
    final batch = _firestore.batch();

    try {
      // Update join request status
      final requestRef = _firestore
          .collection(_joinRequestsCollection)
          .doc(request.id);

      batch.update(requestRef, {
        'status': JoinRequestStatus.accepted.value,
        'respondedAt': Timestamp.now(),
      });

      // Add user to project members
      final projectRef = _firestore
          .collection(_projectsCollection)
          .doc(request.projectId);

      batch.update(projectRef, {
        'members': FieldValue.arrayUnion([request.fromUserId]),
        'updatedAt': Timestamp.now(),
      });

      await batch.commit();
    } catch (e) {
      throw Exception('Failed to accept join request: ${e.toString()}');
    }
  }

  /// Reject join request
  Future<void> rejectJoinRequest(String requestId) async {
    try {
      await updateJoinRequestStatus(
        requestId,
        JoinRequestStatus.rejected.value,
      );
    } catch (e) {
      throw Exception('Failed to reject join request: ${e.toString()}');
    }
  }

  /// Get a specific join request by ID
  Future<JoinRequestModel?> getJoinRequest(String requestId) async {
    try {
      final doc = await _firestore
          .collection(_joinRequestsCollection)
          .doc(requestId)
          .get();

      if (!doc.exists) return null;

      return JoinRequestModel.fromFirestore(doc);
    } catch (e) {
      throw Exception('Failed to get join request: ${e.toString()}');
    }
  }

  /// Delete join request
  Future<void> deleteJoinRequest(String requestId) async {
    try {
      await _firestore
          .collection(_joinRequestsCollection)
          .doc(requestId)
          .delete();
    } catch (e) {
      throw Exception('Failed to delete join request: ${e.toString()}');
    }
  }

  /// Cancel join request (only if pending and sent by current user)
  Future<void> cancelJoinRequest(String requestId) async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      // Get the request first to verify ownership and status
      final request = await getJoinRequest(requestId);
      if (request == null) {
        throw Exception('Join request not found');
      }

      if (request.fromUserId != currentUser.uid) {
        throw Exception('You can only cancel your own join requests');
      }

      if (request.status != JoinRequestStatus.pending) {
        throw Exception('Only pending join requests can be cancelled');
      }

      await deleteJoinRequest(requestId);
    } catch (e) {
      throw Exception('Failed to cancel join request: ${e.toString()}');
    }
  }

  /// Check if user has pending join request for project
  Future<bool> hasPendingJoinRequest(String projectId, String userId) async {
    try {
      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('projectId', isEqualTo: projectId)
          .where('fromUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .limit(1)
          .get();

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      throw Exception('Failed to check pending join request: ${e.toString()}');
    }
  }

  /// Get join request statistics for a user
  Future<Map<String, int>> getJoinRequestStats() async {
    try {
      final currentUser = _authService.userModel;
      if (currentUser == null) {
        throw Exception('User not authenticated');
      }

      final sentRequests = await _firestore
          .collection(_joinRequestsCollection)
          .where('fromUserId', isEqualTo: currentUser.uid)
          .get();

      final receivedRequests = await _firestore
          .collection(_joinRequestsCollection)
          .where('toUserId', isEqualTo: currentUser.uid)
          .get();

      int sentPending = 0, sentAccepted = 0, sentRejected = 0;
      int receivedPending = 0, receivedAccepted = 0, receivedRejected = 0;

      for (final doc in sentRequests.docs) {
        final status = doc.data()['status'] as String?;
        switch (status) {
          case 'pending':
            sentPending++;
            break;
          case 'accepted':
            sentAccepted++;
            break;
          case 'rejected':
            sentRejected++;
            break;
        }
      }

      for (final doc in receivedRequests.docs) {
        final status = doc.data()['status'] as String?;
        switch (status) {
          case 'pending':
            receivedPending++;
            break;
          case 'accepted':
            receivedAccepted++;
            break;
          case 'rejected':
            receivedRejected++;
            break;
        }
      }

      return {
        'sentTotal': sentRequests.docs.length,
        'sentPending': sentPending,
        'sentAccepted': sentAccepted,
        'sentRejected': sentRejected,
        'receivedTotal': receivedRequests.docs.length,
        'receivedPending': receivedPending,
        'receivedAccepted': receivedAccepted,
        'receivedRejected': receivedRejected,
      };
    } catch (e) {
      throw Exception('Failed to get join request stats: ${e.toString()}');
    }
  }

  /// Cleanup old join requests (older than specified days)
  Future<void> cleanupOldJoinRequests({int daysOld = 30}) async {
    try {
      final cutoffDate = DateTime.now().subtract(Duration(days: daysOld));
      final querySnapshot = await _firestore
          .collection(_joinRequestsCollection)
          .where('requestedAt', isLessThan: Timestamp.fromDate(cutoffDate))
          .where('status', whereIn: ['accepted', 'rejected'])
          .get();

      final batch = _firestore.batch();
      for (final doc in querySnapshot.docs) {
        batch.delete(doc.reference);
      }

      if (querySnapshot.docs.isNotEmpty) {
        await batch.commit();
      }
    } catch (e) {
      throw Exception('Failed to cleanup old join requests: ${e.toString()}');
    }
  }
}
