// screens/notifications/notifications_screen.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/app_state.dart';
import '../../models/notification_model.dart';
import '../../models/user_model.dart';
import '../../models/post_model.dart';
import '../../utils/colors.dart';
import '../user_profile_screen.dart';
import '../main_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  void _loadNotifications() {
    AppState.getNotifications().listen((notifications) {
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
      print('📱 Loaded ${notifications.length} notifications in UI');
      for (var n in notifications) {
        print('   - ${n.type}: ${n.postId} - ${n.message}');
      }
    }, onError: (error) {
      print('❌ Error loading notifications: $error');
      setState(() {
        _isLoading = false;
      });
    });
  }

  Future<void> _markAsRead(String notificationId) async {
    await AppState.markNotificationAsRead(notificationId);
    setState(() {});
  }

  Future<void> _markAllAsRead() async {
    await AppState.markAllNotificationsAsRead();
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: BK.card,
        content: Text(
          'All notifications marked as read',
          style: TextStyle(color: BK.text),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteNotification(String notificationId) async {
    await AppState.deleteNotification(notificationId);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: BK.card,
        content: Text(
          'Notification deleted',
          style: TextStyle(color: BK.text),
        ),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _navigateToUserProfile(String userId) {
    final user = AppState.getUserById(userId);
    if (user != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UserProfileScreen(user: user),
        ),
      );
    }
  }

  String _getNotificationMessage(NotificationModel notification) {
    switch (notification.type) {
      case 'follow':
        return 'started following you';
      case 'follow_request':
        return 'wants to follow you';
      case 'follow_approved':
        return 'accepted your follow request';
      case 'like':
        return 'liked your post';
      case 'comment':
        if (notification.message.isNotEmpty &&
            notification.message != 'commented on your post') {
          return 'commented: "${notification.message}"';
        }
        return 'commented on your post';
      case 'comment_like':
        return 'liked your comment';
      case 'reply':
        if (notification.message.isNotEmpty &&
            notification.message != 'replied to your comment') {
          return 'replied: "${notification.message}"';
        }
        return 'replied to your comment';
      case 'reply_like':
        return 'liked your reply';
      case 'tag':
        return 'mentioned you in a post';
      default:
        return notification.message;
    }
  }

  Future<void> _navigateToPostAndComment(
      String postId, {
        String? commentId,
        String? replyId,
      }) async {
    try {
      print('====================================');
      print('🔍 Navigating to post: $postId');
      print('🔍 Comment ID: $commentId');
      print('🔍 Reply ID: $replyId');
      print('====================================');

      // First, check if the post exists
      final postDoc = await FirebaseFirestore.instance
          .collection('posts')
          .doc(postId)
          .get();

      if (!postDoc.exists) {
        print('❌ Post does not exist: $postId');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'Post no longer exists',
                style: TextStyle(color: BK.error),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      final post = PostModel.fromMap(postDoc.data()!);
      print('✅ Post found: ${post.id} by ${post.username}');

      // Check if the user can view this post
      final currentUser = AppState.currentUser;
      final postOwner = AppState.getUserById(post.userId);
      final canView = postOwner?.canViewContent(currentUser?.uid) ?? true;

      if (!canView && currentUser?.uid != post.userId) {
        print('⚠️ Cannot view post (private account)');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'This post is from a private account',
                style: TextStyle(color: BK.error),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        return;
      }

      // Close the notifications screen and navigate to main screen
      if (mounted) {
        print('✅ Navigating to MainScreen with postId: $postId');

        // Use pushAndRemoveUntil to clear the navigation stack
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => MainScreen(
              onLogout: () {},
              initialPostId: postId,
              initialCommentId: commentId ?? replyId,
            ),
          ),
              (route) => false, // Remove all previous routes
        );
      }

    } catch (e) {
      print('❌ Error navigating to post: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: BK.card,
            content: Text(
              'Unable to open post: $e',
              style: TextStyle(color: BK.error),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _handleNotificationTap(NotificationModel notification) async {
    await _markAsRead(notification.id);

    print('====================================');
    print('🖱️ NOTIFICATION TAPPED');
    print('   Type: ${notification.type}');
    print('   Post ID: ${notification.postId}');
    print('   Comment ID: ${notification.commentId}');
    print('   Reply ID: ${notification.replyId}');
    print('   Actor: ${notification.actorName} (${notification.actorId})');
    print('   Message: ${notification.message}');
    print('====================================');

    switch (notification.type) {
      case 'follow':
      case 'follow_request':
      case 'follow_approved':
        print('👉 Navigating to user profile: ${notification.actorId}');
        _navigateToUserProfile(notification.actorId);
        break;

      case 'like':
      case 'comment':
      case 'comment_like':
      case 'reply':
      case 'reply_like':
      case 'tag':
        if (notification.postId != null && notification.postId!.isNotEmpty) {
          print('👉 Navigating to post: ${notification.postId}');
          await _navigateToPostAndComment(
            notification.postId!,
            commentId: notification.commentId,
            replyId: notification.replyId,
          );
        } else {
          print('⚠️ No post ID found, navigating to user profile instead');
          _navigateToUserProfile(notification.actorId);
        }
        break;

      default:
        print('⚠️ Unknown notification type, navigating to user profile');
        _navigateToUserProfile(notification.actorId);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        elevation: 0,
        title: Text(
          'Notifications',
          style: TextStyle(
            color: BK.text,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: BK.text),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          if (_notifications.isNotEmpty)
            TextButton(
              onPressed: _markAllAsRead,
              child: Text(
                'Mark all as read',
                style: TextStyle(
                  color: BK.accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.notifications_none,
              size: 64,
              color: BK.sub.withOpacity(0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No notifications yet',
              style: TextStyle(
                color: BK.text,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When someone likes, comments, or follows you,\nyou\'ll see it here.',
              textAlign: TextAlign.center,
              style: TextStyle(color: BK.sub, fontSize: 14),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: () async {
          _loadNotifications();
          await Future.delayed(const Duration(seconds: 1));
        },
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _notifications.length,
          itemBuilder: (context, index) {
            final notification = _notifications[index];
            final message = _getNotificationMessage(notification);

            return GestureDetector(
              onTap: () => _handleNotificationTap(notification),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: notification.isRead
                      ? BK.card
                      : BK.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: notification.isRead
                        ? BK.border
                        : BK.accent.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [BK.accent, BK.pink],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        notification.icon,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: notification.actorName,
                                  style: TextStyle(
                                    color: BK.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                TextSpan(
                                  text: ' $message',
                                  style: TextStyle(
                                    color: BK.text,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            notification.timeAgo,
                            style: TextStyle(
                              color: BK.sub,
                              fontSize: 11,
                            ),
                          ),
                          // Show preview for comments/replies
                          if ((notification.type == 'comment' || notification.type == 'reply') &&
                              notification.message.isNotEmpty &&
                              notification.message != 'liked your comment' &&
                              notification.message != 'liked your reply' &&
                              notification.message != 'commented on your post' &&
                              notification.message != 'replied to your comment')
                            Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                notification.message.length > 80
                                    ? '💬 "${notification.message.substring(0, 80)}..."'
                                    : '💬 "$notification.message"',
                                style: TextStyle(
                                  color: BK.sub,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: BK.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        size: 16,
                        color: BK.sub,
                      ),
                      onPressed: () => _deleteNotification(notification.id),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}