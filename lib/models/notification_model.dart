import 'package:flutter/material.dart';

class NotificationModel {
  final String id;
  final String userId;
  final String type; // 'follow', 'follow_request', 'follow_approved', 'like', 'comment', 'reply', 'tag'
  final String? postId;
  final String? commentId;
  final String? replyId;
  final String actorId;
  final String actorName;
  final String actorHandle;
  final String message;
  final DateTime timestamp;
  bool isRead;
  bool isSeen;

  NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    this.postId,
    this.commentId,
    this.replyId,
    required this.actorId,
    required this.actorName,
    required this.actorHandle,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.isSeen = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'type': type,
      'postId': postId,
      'commentId': commentId,
      'replyId': replyId,
      'actorId': actorId,
      'actorName': actorName,
      'actorHandle': actorHandle,
      'message': message,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'isRead': isRead,
      'isSeen': isSeen,
    };
  }

  factory NotificationModel.fromMap(Map<String, dynamic> map, String docId) {
    return NotificationModel(
      id: docId,
      userId: map['userId'] ?? '',
      type: map['type'] ?? '',
      postId: map['postId'],
      commentId: map['commentId'],
      replyId: map['replyId'],
      actorId: map['actorId'] ?? '',
      actorName: map['actorName'] ?? '',
      actorHandle: map['actorHandle'] ?? '',
      message: map['message'] ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
      isRead: map['isRead'] ?? false,
      isSeen: map['isSeen'] ?? false,
    );
  }

  String get timeAgo {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${diff.inDays ~/ 7}w ago';
  }

  IconData get icon {
    switch (type) {
      case 'follow':
      case 'follow_request':
        return Icons.person_add;
      case 'follow_approved':
        return Icons.check_circle;
      case 'like':
        return Icons.favorite;
      case 'comment':
        return Icons.comment;
      case 'reply':
        return Icons.reply;
      case 'tag':
        return Icons.alternate_email;
      default:
        return Icons.notifications;
    }
  }
}