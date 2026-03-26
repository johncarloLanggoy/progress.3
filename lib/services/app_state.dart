// services/app_state.dart
import 'dart:async';
import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../models/post_model.dart';
import '../models/notification_model.dart';
import '../utils/colors.dart';
import 'firebase_service.dart';
import 'notification_service.dart';

class AppState {
  static UserModel? _currentUser;
  static UserModel? get currentUser => _currentUser;

  static final List<PostModel> _posts = [];
  static List<PostModel> get posts => _posts;

  static final List<UserModel> _allUsers = [];
  static List<UserModel> get otherUsers =>
      _allUsers.where((u) => u.uid != _currentUser?.uid).toList();

  static final List<VoidCallback> _listeners = [];

  static bool _isFollowingOperationInProgress = false;
  static bool _isUpdating = false;

  static StreamSubscription? _currentUserStreamSubscription;
  static StreamSubscription? _allUsersStreamSubscription;
  static StreamSubscription? _postStreamSubscription;

  static void setCurrentUser(UserModel user) {
    _currentUser = user;
    _notifyListeners();
  }

  static Color gameColor(String game) {
    switch (game) {
      case 'Valorant': return BK.val;
      case 'Roblox': return BK.rblx;
      case 'Minecraft': return BK.mc;
      case 'Crossfire': return BK.cf;
      case 'LoL': return BK.lol;
      default: return BK.accent;
    }
  }

  static void addListener(VoidCallback listener) {
    _listeners.add(listener);
  }

  static void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  static void _notifyListeners() {
    for (var listener in _listeners) {
      listener();
    }
  }

  static void listenToCurrentUser(String uid) {
    _currentUserStreamSubscription?.cancel();
    _currentUserStreamSubscription = FirebaseService.getUserStream(uid).listen((user) {
      if (user != null) {
        _currentUser = user;
        _notifyListeners();
        print('✅ Current user updated: ${user.username}, followers: ${user.followers}, following: ${user.following}');
      }
    }, onError: (error) {
      print('❌ Error listening to current user: $error');
    });
  }

  static void listenToAllUsers() {
    _allUsersStreamSubscription?.cancel();
    _allUsersStreamSubscription = FirebaseService.getAllUsersStream().listen((users) {
      _allUsers.clear();
      _allUsers.addAll(users);

      if (_currentUser != null) {
        final updatedCurrentUser = _allUsers.firstWhere(
              (u) => u.uid == _currentUser!.uid,
          orElse: () => _currentUser!,
        );
        if (updatedCurrentUser.uid == _currentUser!.uid) {
          _currentUser = updatedCurrentUser;
          _notifyListeners();
        }
      }

      _notifyListeners();
      print('✅ All users updated: ${users.length} users');
    }, onError: (error) {
      print('❌ Error listening to all users: $error');
    });
  }

  static void listenToPosts() {
    _postStreamSubscription?.cancel();
    _postStreamSubscription = FirebaseService.getPosts().listen((posts) {
      if (_isUpdating) return;

      _posts.clear();
      _posts.addAll(posts);
      _notifyListeners();
      print('✅ Posts updated: ${posts.length} posts');
    }, onError: (error) {
      print('❌ Error listening to posts: $error');
    });
  }

  static void initializeListeners(String uid) {
    listenToCurrentUser(uid);
    listenToAllUsers();
    listenToPosts();
    print('🎯 All listeners initialized for user: $uid');
  }

  static void clearAll() {
    print('🧹 Clearing AppState...');

    // Cancel all streams
    _currentUserStreamSubscription?.cancel();
    _currentUserStreamSubscription = null;

    _allUsersStreamSubscription?.cancel();
    _allUsersStreamSubscription = null;

    _postStreamSubscription?.cancel();
    _postStreamSubscription = null;

    // Clear all data
    _currentUser = null;
    _posts.clear();
    _allUsers.clear();

    // Reset flags
    _isFollowingOperationInProgress = false;
    _isUpdating = false;

    // Notify listeners to update UI
    _notifyListeners();

    print('✅ AppState cleared successfully');
  }

  static Future<String?> login({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await FirebaseService.signIn(
        email: email,
        password: password,
      );

      if (userCredential != null && userCredential.user != null) {
        final uid = userCredential.user!.uid;
        await FirebaseService.ensureUserExists(uid);
        final user = await FirebaseService.getUserData(uid);
        if (user != null) {
          _currentUser = user;
        }
        initializeListeners(uid);
        print('✅ User logged in successfully: ${user?.username}');
        return null;
      }
      return 'Invalid credentials';
    } catch (e) {
      print('❌ Login error: $e');
      return 'Error: $e';
    }
  }

  static Future<String?> register({
    required String username,
    required String handle,
    required String email,
    required String password,
    required List<String> favoriteGames,
  }) async {
    if (username.trim().isEmpty) return 'Username is required.';
    if (handle.trim().isEmpty) return 'Handle is required.';
    if (!handle.startsWith('@')) return 'Handle must start with @';
    if (email.trim().isEmpty || !email.contains('@')) return 'Enter a valid email.';
    if (password.length < 6) return 'Password must be at least 6 characters.';

    try {
      final userCredential = await FirebaseService.signUp(
        email: email.trim(),
        password: password,
        username: username.trim(),
        handle: handle.trim(),
        favoriteGames: favoriteGames,
        bio: 'New to BLYNK! 🎮',
      );

      if (userCredential != null && userCredential.user != null) {
        final uid = userCredential.user!.uid;
        await FirebaseService.ensureUserExists(uid);
        final user = await FirebaseService.getUserData(uid);
        if (user != null) {
          _currentUser = user;
        }
        initializeListeners(uid);
        print('✅ User registered successfully: ${user?.username}');
        return null;
      }
      return 'Registration failed.';
    } catch (e) {
      print('❌ Registration error: $e');
      return 'Error: $e';
    }
  }

  static Future<void> logout() async {
    print('🚪 Logging out...');

    // Clear all data first
    clearAll();

    // Sign out from Firebase
    await FirebaseService.signOut();

    print('✅ User logged out');
  }

  static Future<void> switchTo(UserModel user) async {
    await FirebaseService.signOut();
    await _currentUserStreamSubscription?.cancel();
    await _allUsersStreamSubscription?.cancel();
    await _postStreamSubscription?.cancel();
    _currentUser = user;
    initializeListeners(user.uid);
    _notifyListeners();
    print('✅ Switched to user: ${user.username}');
  }

  static Future<PostModel> createPost({
    required String game,
    required String content,
    String? imageUrl,
  }) async {
    final user = _currentUser!;
    final post = PostModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      username: user.username,
      handle: user.handle,
      game: game,
      gameColor: gameColor(game),
      content: content,
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );
    await FirebaseService.createPost(post);
    print('✅ Post created by ${user.username}');
    _forceRefresh();
    return post;
  }

  static Future<PostModel> createPostWithBase64({
    required String game,
    required String content,
    String? base64Image,
  }) async {
    final user = _currentUser!;
    final post = PostModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      username: user.username,
      handle: user.handle,
      game: game,
      gameColor: gameColor(game),
      content: content,
      base64Image: base64Image,
      createdAt: DateTime.now(),
    );
    await FirebaseService.createPost(post);
    print('✅ Post with image created by ${user.username}');
    _forceRefresh();
    return post;
  }

  static Future<void> deletePost(String postId) async {
    try {
      if (_currentUser == null) return;
      print('🗑️ AppState: Deleting post $postId');
      await FirebaseService.deletePost(postId, _currentUser!.uid);
      _forceRefresh();
      print('✅ Post deleted successfully');
    } catch (e) {
      print('❌ Error deleting post: $e');
      rethrow;
    }
  }

  static Future<void> deleteComment(String postId, String commentId, [String? parentCommentId]) async {
    try {
      _isUpdating = true;
      print('🗑️ AppState: Deleting comment $commentId from post $postId');
      await FirebaseService.deleteComment(postId, commentId, parentCommentId);
      print('✅ Comment deleted successfully');
      await _forceRefresh();
    } catch (e) {
      print('❌ Error deleting comment: $e');
      rethrow;
    } finally {
      _isUpdating = false;
    }
  }

  static Future<void> toggleLike(String postId) async {
    if (_currentUser != null) {
      await FirebaseService.toggleLike(postId, _currentUser!.uid);
      _forceRefresh();
    }
  }

  static Future<void> toggleCommentLike(String postId, String commentId) async {
    if (_currentUser != null) {
      await FirebaseService.toggleCommentLike(postId, commentId, _currentUser!.uid);
      _forceRefresh();
    }
  }

  static Future<void> toggleReplyLike(String postId, String commentId, String replyId) async {
    if (_currentUser != null) {
      await FirebaseService.toggleReplyLike(postId, commentId, replyId, _currentUser!.uid);
      _forceRefresh();
    }
  }

  static Future<void> addComment(String postId, CommentModel comment) async {
    try {
      _isUpdating = true;
      await FirebaseService.addComment(postId, comment);
      print('✅ Comment added to post $postId by ${comment.username}');
      await _forceRefresh();
    } catch (e) {
      print('❌ Error adding comment: $e');
      rethrow;
    } finally {
      _isUpdating = false;
    }
  }

  static Future<void> addReply(String postId, String commentId, CommentModel reply) async {
    try {
      _isUpdating = true;
      print('📝 AppState: Adding reply to post $postId, comment $commentId');
      await FirebaseService.addReply(postId, commentId, reply);
      print('✅ Reply added to comment $commentId by ${reply.username}');
      await _forceRefresh();
    } catch (e) {
      print('❌ AppState: Error adding reply: $e');
      rethrow;
    } finally {
      _isUpdating = false;
    }
  }

  static Future<void> updateUser(UserModel updatedUser) async {
    await FirebaseService.updateUser(updatedUser);
    print('✅ User updated: ${updatedUser.username}');
    _forceRefresh();
  }

  static UserModel? getUserById(String uid) {
    try {
      return _allUsers.firstWhere((u) => u.uid == uid);
    } catch (_) {
      return null;
    }
  }

  static Stream<UserModel?> getCurrentUserStream() {
    if (_currentUser == null) return Stream.empty();
    return FirebaseService.getUserStream(_currentUser!.uid);
  }

  static Future<void> _forceRefresh() async {
    await Future.delayed(const Duration(milliseconds: 200));
    _postStreamSubscription?.cancel();
    _postStreamSubscription = FirebaseService.getPosts().listen((posts) {
      _posts.clear();
      _posts.addAll(posts);
      _notifyListeners();
      print('✅ Posts refreshed: ${posts.length} posts');
    }, onError: (error) {
      print('❌ Error refreshing posts: $error');
    });
    _notifyListeners();
  }

  static PostModel? findPostById(String postId) {
    try {
      return _posts.firstWhere((p) => p.id == postId);
    } catch (_) {
      return null;
    }
  }

  static CommentModel? findCommentInPost(String postId, String commentId) {
    final post = findPostById(postId);
    if (post == null) return null;
    try {
      return post.commentList.firstWhere((c) => c.id == commentId);
    } catch (_) {
      return null;
    }
  }

  static CommentModel? findReplyInPost(String postId, String replyId) {
    final post = findPostById(postId);
    if (post == null) return null;
    return post.findReplyDeep(replyId);
  }

  static Future<void> followUser(String userIdToFollow) async {
    if (_currentUser == null) return;
    final targetUser = getUserById(userIdToFollow);
    if (targetUser == null) return;
    if (_currentUser!.isFollowing(userIdToFollow)) return;
    if (_currentUser!.hasSentRequest(userIdToFollow)) return;
    if (_isFollowingOperationInProgress) return;

    _isFollowingOperationInProgress = true;

    try {
      if (targetUser.isPrivate) {
        _currentUser!.requestFollow(userIdToFollow);
        targetUser.receiveFollowRequest(_currentUser!.uid);
        _notifyListeners();
        await FirebaseService.requestFollow(_currentUser!.uid, userIdToFollow);
      } else {
        _currentUser!.follow(userIdToFollow);
        targetUser.addFollower(_currentUser!.uid);
        _notifyListeners();
        await FirebaseService.followUser(_currentUser!.uid, userIdToFollow);
      }
      _forceRefresh();
    } catch (e) {
      print('❌ Error in followUser: $e');
      rethrow;
    } finally {
      _isFollowingOperationInProgress = false;
    }
  }

  static Future<void> unfollowUser(String userIdToUnfollow) async {
    if (_currentUser == null) return;
    final targetUser = getUserById(userIdToUnfollow);
    if (targetUser == null) return;
    if (_isFollowingOperationInProgress) return;

    _isFollowingOperationInProgress = true;

    try {
      _currentUser!.unfollow(userIdToUnfollow);
      if (targetUser.isPrivate) {
        targetUser.approvedFollowers.remove(_currentUser!.uid);
      }
      targetUser.removeFollower(_currentUser!.uid);
      _notifyListeners();
      await FirebaseService.unfollowUser(_currentUser!.uid, userIdToUnfollow);
      _forceRefresh();
    } catch (e) {
      print('❌ Error in unfollowUser: $e');
      rethrow;
    } finally {
      _isFollowingOperationInProgress = false;
    }
  }

  static Future<void> approveFollower(String userId) async {
    if (_currentUser == null) return;
    final requester = getUserById(userId);
    if (requester == null) return;

    try {
      _currentUser!.approveFollower(userId);
      requester.follow(_currentUser!.uid);
      _notifyListeners();
      await FirebaseService.approveFollower(_currentUser!.uid, userId);
      _forceRefresh();
    } catch (e) {
      print('❌ Approve follower error: $e');
      rethrow;
    }
  }

  static Future<void> rejectFollower(String userId) async {
    if (_currentUser == null) return;
    final requester = getUserById(userId);
    if (requester == null) return;

    try {
      _currentUser!.rejectFollower(userId);
      requester.sentRequests.remove(_currentUser!.uid);
      _notifyListeners();
      await FirebaseService.rejectFollower(_currentUser!.uid, userId);
      _forceRefresh();
    } catch (e) {
      print('❌ Reject follower error: $e');
      rethrow;
    }
  }

  static bool isFollowing(String userId) {
    return _currentUser?.isFollowing(userId) ?? false;
  }

  static bool hasSentFollowRequest(String userId) {
    return _currentUser?.hasSentRequest(userId) ?? false;
  }

  static List<UserModel> getFollowingUsers() {
    if (_currentUser == null) return [];
    return _currentUser!.followingList
        .map((uid) => getUserById(uid))
        .where((user) => user != null)
        .cast<UserModel>()
        .toList();
  }

  static List<UserModel> getFollowers() {
    if (_currentUser == null) return [];
    return _currentUser!.followersList
        .map((uid) => getUserById(uid))
        .where((user) => user != null)
        .cast<UserModel>()
        .toList();
  }

  static List<UserModel> getPendingRequests() {
    if (_currentUser == null) return [];
    final pendingUserIds = _currentUser!.pendingRequests;
    return pendingUserIds
        .map((uid) => getUserById(uid))
        .where((user) => user != null)
        .cast<UserModel>()
        .toList();
  }

  static bool isPostLiked(String postId) {
    try {
      final post = _posts.firstWhere((p) => p.id == postId);
      final currentUserId = _currentUser?.uid;
      if (currentUserId != null) {
        return post.isLikedBy(currentUserId);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static bool isPostBookmarked(String postId) {
    try {
      final post = _posts.firstWhere((p) => p.id == postId);
      final currentUserId = _currentUser?.uid;
      if (currentUserId != null) {
        return post.isBookmarkedBy(currentUserId);
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> toggleBookmark(String postId) async {
    try {
      final post = _posts.firstWhere((p) => p.id == postId);
      if (_currentUser != null) {
        post.toggleBookmark(_currentUser!.uid);
        _notifyListeners();
        print('📑 Bookmark toggled for post $postId');
      }
    } catch (e) {
      print('❌ Error toggling bookmark: $e');
    }
  }

  static Stream<List<NotificationModel>> getNotifications() {
    if (_currentUser == null) return Stream.empty();
    return NotificationService.getNotifications(_currentUser!.uid);
  }

  static Stream<int> getUnreadNotificationCount() {
    if (_currentUser == null) return Stream.empty();
    return NotificationService.getUnreadCount(_currentUser!.uid);
  }

  static Future<void> markNotificationAsRead(String notificationId) async {
    if (_currentUser == null) return;
    await NotificationService.markAsRead(_currentUser!.uid, notificationId);
    print('🔔 Marked notification $notificationId as read');
  }

  static Future<void> markAllNotificationsAsRead() async {
    if (_currentUser == null) return;
    await NotificationService.markAllAsRead(_currentUser!.uid);
    print('🔔 Marked all notifications as read');
  }

  static Future<void> deleteNotification(String notificationId) async {
    if (_currentUser == null) return;
    await NotificationService.deleteNotification(_currentUser!.uid, notificationId);
    print('🗑️ Deleted notification $notificationId');
  }

  static Future<void> markPendingRequestsAsSeen() async {
    if (_currentUser == null) return;
    _currentUser!.requestsSeen = true;
    await FirebaseService.markPendingRequestsAsSeen(_currentUser!.uid);
    _notifyListeners();
    print('👥 Pending requests marked as seen');
  }

  static PostModel? getPostById(String postId) {
    try {
      return _posts.firstWhere((p) => p.id == postId);
    } catch (_) {
      return null;
    }
  }

  static List<CommentModel> getPostComments(String postId) {
    final post = getPostById(postId);
    return post?.commentList ?? [];
  }

  static int getTotalCommentCount(String postId) {
    final post = getPostById(postId);
    return post?.comments ?? 0;
  }

  static void printState() {
    print('========== APP STATE DEBUG ==========');
    print('Current User: ${_currentUser?.username} (${_currentUser?.uid})');
    print('Total Posts: ${_posts.length}');
    print('Total Users: ${_allUsers.length}');
    print('Following: ${_currentUser?.following}');
    print('Followers: ${_currentUser?.followers}');
    print('Pending Requests: ${_currentUser?.pendingRequests.length}');
    print('Sent Requests: ${_currentUser?.sentRequests.length}');
    print('======================================');
  }
}