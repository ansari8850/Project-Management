import 'package:cloud_firestore/cloud_firestore.dart';

enum JoinRequestStatus {
  pending,
  accepted,
  rejected;

  String get value {
    switch (this) {
      case JoinRequestStatus.pending:
        return 'pending';
      case JoinRequestStatus.accepted:
        return 'accepted';
      case JoinRequestStatus.rejected:
        return 'rejected';
    }
  }

  String get displayName {
    switch (this) {
      case JoinRequestStatus.pending:
        return 'Pending';
      case JoinRequestStatus.accepted:
        return 'Accepted';
      case JoinRequestStatus.rejected:
        return 'Rejected';
    }
  }

  static JoinRequestStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return JoinRequestStatus.pending;
      case 'accepted':
        return JoinRequestStatus.accepted;
      case 'rejected':
        return JoinRequestStatus.rejected;
      default:
        return JoinRequestStatus.pending;
    }
  }
}

class JoinRequestModel {
  final String id;
  final String projectId;
  final String fromUserId;
  final String toUserId;
  final String message;
  final JoinRequestStatus status;
  final DateTime requestedAt;
  final DateTime? respondedAt;
  final String? userName;
  final String? userEmail;
  final String? projectName;

  const JoinRequestModel({
    required this.id,
    required this.projectId,
    required this.fromUserId,
    required this.toUserId,
    required this.message,
    required this.status,
    required this.requestedAt,
    this.respondedAt,
    this.userName,
    this.userEmail,
    this.projectName,
  }) : assert(id != ''),
       assert(projectId != ''),
       assert(fromUserId != ''),
       assert(toUserId != '');

  factory JoinRequestModel.fromFirestore(DocumentSnapshot doc) {
    if (!doc.exists) {
      throw StateError('Document does not exist');
    }

    try {
      final data = doc.data() as Map<String, dynamic>?;

      if (data == null) {
        throw FormatException('Document data is null');
      }

      return JoinRequestModel(
        id: doc.id,
        projectId: data['projectId'] as String? ?? '',
        fromUserId: data['fromUserId'] as String? ?? '',
        toUserId: data['toUserId'] as String? ?? '',
        message: data['message'] as String? ?? '',
        status: JoinRequestStatus.fromString(
          data['status'] as String? ?? 'pending',
        ),
        requestedAt:
            (data['requestedAt'] as Timestamp?)?.toDate() ??
            (data['createdAt'] as Timestamp?)?.toDate() ??
            DateTime.now(),
        respondedAt: (data['respondedAt'] as Timestamp?)?.toDate(),
        userName: data['userName'] as String?,
        userEmail: data['userEmail'] as String?,
        projectName: data['projectName'] as String?,
      );
    } catch (e) {
      throw FormatException(
        'Failed to create JoinRequestModel from Firestore: ${e.toString()}',
      );
    }
  }

  factory JoinRequestModel.fromMap(Map<String, dynamic> data, String id) {
    try {
      return JoinRequestModel(
        id: id,
        projectId: data['projectId'] as String? ?? '',
        fromUserId: data['fromUserId'] as String? ?? '',
        toUserId: data['toUserId'] as String? ?? '',
        message: data['message'] as String? ?? '',
        status: JoinRequestStatus.fromString(
          data['status'] as String? ?? 'pending',
        ),
        requestedAt:
            (data['requestedAt'] as Timestamp?)?.toDate() ??
            (data['createdAt'] as Timestamp?)?.toDate() ??
            DateTime.now(),
        respondedAt: (data['respondedAt'] as Timestamp?)?.toDate(),
        userName: data['userName'] as String?,
        userEmail: data['userEmail'] as String?,
        projectName: data['projectName'] as String?,
      );
    } catch (e) {
      throw FormatException(
        'Failed to create JoinRequestModel from Map: ${e.toString()}',
      );
    }
  }

  Map<String, dynamic> toFirestore() {
    final Map<String, dynamic> data = {
      'projectId': projectId,
      'fromUserId': fromUserId,
      'toUserId': toUserId,
      'message': message,
      'status': status.value,
      'requestedAt': Timestamp.fromDate(requestedAt),
    };

    if (respondedAt != null) {
      data['respondedAt'] = Timestamp.fromDate(respondedAt!);
    }
    if (userName != null) {
      data['userName'] = userName;
    }
    if (userEmail != null) {
      data['userEmail'] = userEmail;
    }
    if (projectName != null) {
      data['projectName'] = projectName;
    }

    return data;
  }

  Map<String, dynamic> toMap() {
    return toFirestore();
  }

  // Create a copy with updated fields
  JoinRequestModel copyWith({
    String? id,
    String? projectId,
    String? fromUserId,
    String? toUserId,
    String? message,
    JoinRequestStatus? status,
    DateTime? requestedAt,
    DateTime? respondedAt,
    String? userName,
    String? userEmail,
    String? projectName,
  }) {
    return JoinRequestModel(
      id: id ?? this.id,
      projectId: projectId ?? this.projectId,
      fromUserId: fromUserId ?? this.fromUserId,
      toUserId: toUserId ?? this.toUserId,
      message: message ?? this.message,
      status: status ?? this.status,
      requestedAt: requestedAt ?? this.requestedAt,
      respondedAt: respondedAt ?? this.respondedAt,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      projectName: projectName ?? this.projectName,
    );
  }

  // Utility getters
  bool get isPending => status == JoinRequestStatus.pending;
  bool get isAccepted => status == JoinRequestStatus.accepted;
  bool get isRejected => status == JoinRequestStatus.rejected;
  bool get isResponded => respondedAt != null;

  // Status update methods
  JoinRequestModel accept() {
    return copyWith(
      status: JoinRequestStatus.accepted,
      respondedAt: DateTime.now(),
    );
  }

  JoinRequestModel reject() {
    return copyWith(
      status: JoinRequestStatus.rejected,
      respondedAt: DateTime.now(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is JoinRequestModel &&
        other.id == id &&
        other.projectId == projectId &&
        other.fromUserId == fromUserId &&
        other.toUserId == toUserId &&
        other.message == message &&
        other.status == status &&
        other.requestedAt == requestedAt &&
        other.respondedAt == respondedAt &&
        other.userName == userName &&
        other.userEmail == userEmail &&
        other.projectName == projectName;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      projectId,
      fromUserId,
      toUserId,
      message,
      status,
      requestedAt,
      respondedAt,
      userName,
      userEmail,
      projectName,
    );
  }

  @override
  String toString() {
    return 'JoinRequestModel('
        'id: $id, '
        'projectId: $projectId, '
        'projectName: $projectName, '
        'fromUserId: $fromUserId, '
        'toUserId: $toUserId, '
        'message: $message, '
        'status: $status, '
        'requestedAt: $requestedAt, '
        'respondedAt: $respondedAt, '
        'userName: $userName, '
        'userEmail: $userEmail'
        ')';
  }
}
