// services/notification_service.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Create a notification
  static Future<void> createNotification({
    required String userId,
    required String type,
    required String actorId,
    required String actorName,
    required String actorHandle,
    required String message,
    String? postId,
    String? commentId,
    String? replyId,
  }) async {
    try {
      // Don't create notification for yourself
      if (userId == actorId) {
        print('⚠️ Skipping notification - same user');
        return;
      }

      // For comment and reply notifications, store a meaningful preview
      String finalMessage = message;
      if ((type == 'comment' || type == 'reply')) {
        // Make sure the message is properly formatted
        if (message.isEmpty ||
            message == 'commented on your post' ||
            message == 'replied to your comment') {
          finalMessage = '${actorName} ${type == 'comment' ? 'commented' : 'replied'}';
        }
      }

      final notification = NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: userId,
        type: type,
        postId: postId,
        commentId: commentId,
        replyId: replyId,
        actorId: actorId,
        actorName: actorName,
        actorHandle: actorHandle,
        message: finalMessage,
        timestamp: DateTime.now(),
      );

      print('📝 Creating notification for user: $userId');
      print('   Type: $type');
      print('   Actor: $actorName');
      print('   Post ID: $postId');
      print('   Comment ID: $commentId');
      print('   Message: $finalMessage');

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notification.id)
          .set(notification.toMap());

      print('✅ Notification created successfully for user: $userId');

      await _firestore.collection('users').doc(userId).update({
        'lastNotificationAt': FieldValue.serverTimestamp(),
      }).catchError((e) {
        print('⚠️ Could not update lastNotificationAt: $e');
      });

    } catch (e) {
      print('❌ Error creating notification: $e');
      if (e is FirebaseException) {
        print('   Error code: ${e.code}');
        print('   Error message: ${e.message}');
      }
    }
  }

  // Get notifications stream for a user
  static Stream<List<NotificationModel>> getNotifications(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      final notifications = snapshot.docs
          .map((doc) => NotificationModel.fromMap(doc.data(), doc.id))
          .toList();
      print('📬 Loaded ${notifications.length} notifications for user $userId');
      return notifications;
    });
  }

  // Get unread count
  static Stream<int> getUnreadCount(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) {
      final count = snapshot.docs.length;
      if (count > 0) {
        print('🔔 User $userId has $count unread notifications');
      }
      return count;
    });
  }

  // Mark notification as read
  static Future<void> markAsRead(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'isRead': true});
      print('✅ Marked notification $notificationId as read');
    } catch (e) {
      print('❌ Error marking notification as read: $e');
    }
  }

  // Mark all notifications as read
  static Future<void> markAllAsRead(String userId) async {
    try {
      final batch = _firestore.batch();
      final notifications = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('isRead', isEqualTo: false)
          .get();

      for (var doc in notifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();
      print('✅ Marked ${notifications.docs.length} notifications as read');
    } catch (e) {
      print('❌ Error marking all as read: $e');
    }
  }

  // Delete notification
  static Future<void> deleteNotification(String userId, String notificationId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .delete();
      print('✅ Deleted notification $notificationId');
    } catch (e) {
      print('❌ Error deleting notification: $e');
    }
  }
}