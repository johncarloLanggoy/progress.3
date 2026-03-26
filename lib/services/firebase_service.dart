// services/firebase_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/user_model.dart';
import '../models/post_model.dart';
import '../models/chat_model.dart';
import 'notification_service.dart';

class FirebaseService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ==================== AUTH METHODS ====================

  static Future<UserCredential?> signUp({
    required String email,
    required String password,
    required String username,
    required String handle,
    required List<String> favoriteGames,
    required String bio,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        final user = UserModel(
          uid: userCredential.user!.uid,
          username: username,
          handle: handle,
          email: email,
          bio: bio,
          favoriteGames: favoriteGames,
        );

        await _firestore.collection('users').doc(user.uid).set(user.toMap());
        print('✅ User created successfully: ${user.username}');
        return userCredential;
      }
      return null;
    } catch (e) {
      print('❌ Sign up error: $e');
      return null;
    }
  }

  static Future<UserCredential?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      print('✅ User signed in: ${userCredential.user?.email}');
      return userCredential;
    } catch (e) {
      print('❌ Sign in error: $e');
      return null;
    }
  }

  static Future<void> signOut() async {
    await _auth.signOut();
    print('✅ User signed out');
  }

  // ==================== USER METHODS ====================

  static Stream<UserModel?> getUserStream(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((doc) {
      if (doc.exists) {
        return UserModel.fromMap(doc.data()!);
      }
      return null;
    });
  }

  static Future<UserModel?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists) {
        return UserModel.fromMap(doc.data()!);
      }
    } catch (e) {
      print('❌ Get user error: $e');
    }
    return null;
  }

  static Future<void> updateUser(UserModel user) async {
    try {
      await _firestore.collection('users').doc(user.uid).update(user.toMap());
      print('✅ User updated: ${user.username}');
    } catch (e) {
      print('❌ Update user error: $e');
    }
  }

  static Stream<List<UserModel>> getAllUsersStream() {
    return _firestore.collection('users').snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => UserModel.fromMap(doc.data()))
          .toList();
    });
  }

  static Future<List<UserModel>> getAllUsers() async {
    try {
      final snapshot = await _firestore.collection('users').get();
      return snapshot.docs.map((doc) => UserModel.fromMap(doc.data())).toList();
    } catch (e) {
      print('❌ Get all users error: $e');
      return [];
    }
  }

  static Future<void> ensureUserExists(String uid) async {
    try {
      final userRef = _firestore.collection('users').doc(uid);
      final userDoc = await userRef.get();

      if (!userDoc.exists) {
        final user = await getUserData(uid);
        if (user != null) {
          await userRef.set(user.toMap());
          print('✅ Created user document for: $uid');
        }
      }
    } catch (e) {
      print('❌ Error ensuring user exists: $e');
    }
  }

  // ==================== POST METHODS ====================

  static Future<void> createPost(PostModel post) async {
    try {
      await _firestore.collection('posts').doc(post.id).set(post.toMap());
      print('✅ Post created: ${post.id}');

      final userRef = _firestore.collection('users').doc(post.userId);
      await userRef.update({
        'posts': FieldValue.increment(1),
      });
    } catch (e) {
      print('❌ Create post error: $e');
    }
  }

  static Future<void> deletePost(String postId, String userId) async {
    try {
      print('🗑️ Deleting post: $postId by user: $userId');

      final postRef = _firestore.collection('posts').doc(postId);
      final postDoc = await postRef.get();

      if (!postDoc.exists) {
        throw Exception('Post not found');
      }

      final post = PostModel.fromMap(postDoc.data()!);

      if (post.userId != userId) {
        throw Exception('You can only delete your own posts');
      }

      await postRef.delete();

      final userRef = _firestore.collection('users').doc(userId);
      await userRef.update({
        'posts': FieldValue.increment(-1),
      });

      print('✅ Post deleted successfully: $postId');
    } catch (e) {
      print('❌ Error deleting post: $e');
      rethrow;
    }
  }

  static Stream<List<PostModel>> getPosts() {
    return _firestore
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => PostModel.fromMap(doc.data()))
          .toList();
    });
  }

  static Future<void> toggleLike(String postId, String userId) async {
    try {
      final postRef = _firestore.collection('posts').doc(postId);
      final postDoc = await postRef.get();
      if (!postDoc.exists) return;

      final post = PostModel.fromMap(postDoc.data()!);
      final postOwner = await getUserData(post.userId);

      if (post.isLikedBy(userId)) {
        await postRef.update({
          'likes': FieldValue.increment(-1),
          'userLikes.$userId': false,
        });
        print('👎 User $userId unliked post $postId');
      } else {
        await postRef.update({
          'likes': FieldValue.increment(1),
          'userLikes.$userId': true,
        });
        print('👍 User $userId liked post $postId');

        if (post.userId != userId && postOwner != null) {
          final currentUser = await getUserData(userId);
          if (currentUser != null) {
            await NotificationService.createNotification(
              userId: post.userId,
              type: 'like',
              actorId: userId,
              actorName: currentUser.username,
              actorHandle: currentUser.handle,
              postId: postId,
              message: '${currentUser.username} liked your post',
            );
          }
        }
      }
    } catch (e) {
      print('❌ Toggle like error: $e');
    }
  }

  static Future<void> toggleCommentLike(
      String postId,
      String commentId,
      String userId,
      ) async {
    try {
      final postRef = _firestore.collection('posts').doc(postId);
      final postDoc = await postRef.get();

      if (!postDoc.exists) return;

      final post = PostModel.fromMap(postDoc.data()!);

      CommentModel? targetComment;
      for (var comment in post.commentList) {
        if (comment.id == commentId) {
          targetComment = comment;
          break;
        }
      }

      if (targetComment == null) return;

      final isLiked = targetComment.isLikedBy(userId);
      if (isLiked) {
        targetComment.userLikes[userId] = false;
        targetComment.likes--;
        print('👎 User $userId unliked comment $commentId');
      } else {
        targetComment.userLikes[userId] = true;
        targetComment.likes++;
        print('👍 User $userId liked comment $commentId');

        if (targetComment.userId != userId) {
          final currentUser = await getUserData(userId);
          if (currentUser != null) {
            await NotificationService.createNotification(
              userId: targetComment.userId,
              type: 'comment_like',
              actorId: userId,
              actorName: currentUser.username,
              actorHandle: currentUser.handle,
              postId: postId,
              commentId: commentId,
              message: '${currentUser.username} liked your comment',
            );
          }
        }
      }

      final List<CommentModel> updatedComments = [];
      for (var comment in post.commentList) {
        if (comment.id == commentId) {
          updatedComments.add(targetComment);
        } else {
          updatedComments.add(comment);
        }
      }

      await postRef.update({
        'commentList': updatedComments.map((c) => c.toMap()).toList(),
      });

    } catch (e) {
      print('❌ Error toggling comment like: $e');
    }
  }

  static Future<void> toggleReplyLike(
      String postId,
      String commentId,
      String replyId,
      String userId,
      ) async {
    try {
      final postRef = _firestore.collection('posts').doc(postId);
      final postDoc = await postRef.get();

      if (!postDoc.exists) return;

      final post = PostModel.fromMap(postDoc.data()!);

      CommentModel? parentComment;
      CommentModel? targetReply;

      void findReplyInComments(List<CommentModel> comments) {
        for (var comment in comments) {
          if (comment.id == commentId) {
            parentComment = comment;
            bool findReply(List<CommentModel> replies) {
              for (var reply in replies) {
                if (reply.id == replyId) {
                  targetReply = reply;
                  return true;
                }
                if (findReply(reply.replies)) {
                  return true;
                }
              }
              return false;
            }
            findReply(parentComment!.replies);
            return;
          }
        }
      }

      findReplyInComments(post.commentList);

      if (parentComment == null || targetReply == null) {
        print('⚠️ Could not find reply $replyId in comment $commentId');
        return;
      }

      final isLiked = targetReply!.isLikedBy(userId);
      if (isLiked) {
        targetReply!.userLikes[userId] = false;
        targetReply!.likes--;
        print('👎 User $userId unliked reply $replyId');
      } else {
        targetReply!.userLikes[userId] = true;
        targetReply!.likes++;
        print('👍 User $userId liked reply $replyId');

        if (targetReply!.userId != userId) {
          final currentUser = await getUserData(userId);
          if (currentUser != null) {
            await NotificationService.createNotification(
              userId: targetReply!.userId,
              type: 'reply_like',
              actorId: userId,
              actorName: currentUser.username,
              actorHandle: currentUser.handle,
              postId: postId,
              commentId: commentId,
              replyId: replyId,
              message: '${currentUser.username} liked your reply',
            );
          }
        }
      }

      final List<CommentModel> updatedComments = [];
      for (var comment in post.commentList) {
        if (comment.id == commentId) {
          updatedComments.add(parentComment!);
        } else {
          updatedComments.add(comment);
        }
      }

      await postRef.update({
        'commentList': updatedComments.map((c) => c.toMap()).toList(),
      });

    } catch (e) {
      print('❌ Error toggling reply like: $e');
    }
  }

  // Helper method to count nested replies recursively
  static int _countRepliesRecursive(CommentModel comment) {
    int count = comment.replies.length;
    for (var reply in comment.replies) {
      count += _countRepliesRecursive(reply);
    }
    return count;
  }

  static Future<void> addComment(String postId, CommentModel comment) async {
    try {
      final postRef = _firestore.collection('posts').doc(postId);

      await _firestore.runTransaction((transaction) async {
        final postDoc = await transaction.get(postRef);
        if (!postDoc.exists) return;

        final post = PostModel.fromMap(postDoc.data()!);

        final updatedComments = [...post.commentList, comment];

        int totalCommentCount = updatedComments.length;
        for (var c in updatedComments) {
          totalCommentCount += _countRepliesRecursive(c);
        }

        transaction.update(postRef, {
          'comments': totalCommentCount,
          'commentList': updatedComments.map((c) => c.toMap()).toList(),
        });

        print('💬 User ${comment.userId} commented on post $postId');
        print('📊 Total comments count: $totalCommentCount');
      });

      final postDoc = await postRef.get();
      if (postDoc.exists) {
        final post = PostModel.fromMap(postDoc.data()!);
        if (post.userId != comment.userId) {
          final currentUser = await getUserData(comment.userId);
          if (currentUser != null) {
            final commentPreview = comment.text.length > 80
                ? '${comment.text.substring(0, 80)}...'
                : comment.text;
            await NotificationService.createNotification(
              userId: post.userId,
              type: 'comment',
              actorId: comment.userId,
              actorName: currentUser.username,
              actorHandle: currentUser.handle,
              postId: postId,
              commentId: comment.id,
              message: '"$commentPreview"',
            );
          }
        }
      }
    } catch (e) {
      print('❌ Add comment error: $e');
    }
  }

  // Helper method to find a reply in the comment tree
  static CommentModel? _findReplyInTree(CommentModel comment, String replyId) {
    for (var reply in comment.replies) {
      if (reply.id == replyId) {
        return reply;
      }
      final found = _findReplyInTree(reply, replyId);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  // Helper to find the target user ID for notification
  static Future<String?> _findTargetUser(String postId, String targetId) async {
    final postDoc = await _firestore.collection('posts').doc(postId).get();
    if (!postDoc.exists) return null;

    final post = PostModel.fromMap(postDoc.data()!);

    for (var comment in post.commentList) {
      if (comment.id == targetId) {
        return comment.userId;
      }
      final reply = _findReplyInTree(comment, targetId);
      if (reply != null) {
        return reply.userId;
      }
    }
    return null;
  }

  static Future<void> addReply(String postId, String targetId, CommentModel reply) async {
    try {
      print('📝 FirebaseService: Adding reply to post $postId, target $targetId');
      print('📝 Reply text: ${reply.text}');
      print('📝 Reply author: ${reply.username}');

      final postRef = _firestore.collection('posts').doc(postId);

      await _firestore.runTransaction((transaction) async {
        final postDoc = await transaction.get(postRef);
        if (!postDoc.exists) {
          throw Exception('Post not found');
        }

        final post = PostModel.fromMap(postDoc.data()!);

        bool found = false;

        for (int i = 0; i < post.commentList.length; i++) {
          final comment = post.commentList[i];

          if (comment.id == targetId) {
            comment.addReply(reply);
            found = true;
            print('✅ Added reply to comment $targetId');
            break;
          }

          final targetReply = _findReplyInTree(comment, targetId);
          if (targetReply != null) {
            targetReply.addReply(reply);
            found = true;
            print('✅ Added nested reply to reply $targetId');
            break;
          }
        }

        if (!found) {
          throw Exception('Target not found: $targetId');
        }

        int totalCommentCount = post.commentList.length;
        for (var comment in post.commentList) {
          totalCommentCount += _countRepliesRecursive(comment);
        }

        final updatedPostMap = post.toMap();
        transaction.update(postRef, {
          'comments': totalCommentCount,
          'commentList': updatedPostMap['commentList'],
        });

        print('✅ Reply added successfully to post $postId');
        print('📊 Updated total comments count: $totalCommentCount');
      });

      final targetUser = await _findTargetUser(postId, targetId);
      if (targetUser != null && targetUser != reply.userId) {
        final currentUser = await getUserData(reply.userId);
        if (currentUser != null) {
          final replyPreview = reply.text.length > 80
              ? '${reply.text.substring(0, 80)}...'
              : reply.text;
          await NotificationService.createNotification(
            userId: targetUser,
            type: 'reply',
            actorId: reply.userId,
            actorName: currentUser.username,
            actorHandle: currentUser.handle,
            postId: postId,
            commentId: targetId,
            replyId: reply.id,
            message: '"$replyPreview"',
          );
        }
      }

    } catch (e) {
      print('❌ FirebaseService: Error adding reply: $e');
      rethrow;
    }
  }

  // Helper method to delete a reply from a comment (including nested replies)
  static bool _deleteReplyFromComment(CommentModel comment, String replyId) {
    for (int i = 0; i < comment.replies.length; i++) {
      if (comment.replies[i].id == replyId) {
        comment.replies.removeAt(i);
        return true;
      }
    }

    for (var reply in comment.replies) {
      if (_deleteReplyFromComment(reply, replyId)) {
        return true;
      }
    }

    return false;
  }

  static Future<void> deleteComment(String postId, String commentId, [String? parentCommentId]) async {
    try {
      print('🗑️ FirebaseService: Deleting comment $commentId from post $postId');
      print('   Parent comment ID: $parentCommentId');

      final postRef = _firestore.collection('posts').doc(postId);

      await _firestore.runTransaction((transaction) async {
        final postDoc = await transaction.get(postRef);
        if (!postDoc.exists) {
          throw Exception('Post not found');
        }

        final post = PostModel.fromMap(postDoc.data()!);

        if (parentCommentId != null) {
          bool found = false;

          for (int i = 0; i < post.commentList.length; i++) {
            final comment = post.commentList[i];

            if (comment.id == parentCommentId) {
              final deleted = _deleteReplyFromComment(comment, commentId);
              if (deleted) {
                found = true;
                print('✅ Deleted reply $commentId from comment ${comment.id}');
              }
              break;
            }

            final parentReply = _findReplyInTree(comment, parentCommentId);
            if (parentReply != null) {
              final deleted = _deleteReplyFromComment(parentReply, commentId);
              if (deleted) {
                found = true;
                print('✅ Deleted nested reply $commentId from reply ${parentReply.id}');
              }
              break;
            }
          }

          if (!found) {
            print('⚠️ Could not find parent comment/reply: $parentCommentId');
            throw Exception('Parent comment/reply not found');
          }
        } else {
          final commentExists = post.commentList.any((c) => c.id == commentId);
          if (!commentExists) {
            throw Exception('Comment not found');
          }
          post.commentList.removeWhere((c) => c.id == commentId);
          print('✅ Deleted top-level comment $commentId');
        }

        int totalCommentCount = post.commentList.length;
        for (var comment in post.commentList) {
          totalCommentCount += _countRepliesRecursive(comment);
        }

        final updatedPostMap = post.toMap();
        transaction.update(postRef, {
          'comments': totalCommentCount,
          'commentList': updatedPostMap['commentList'],
        });

        print('✅ Comment deleted successfully from post $postId');
        print('📊 Updated total comments count: $totalCommentCount');
      });

    } catch (e) {
      print('❌ FirebaseService: Error deleting comment: $e');
      rethrow;
    }
  }

  // ==================== FOLLOW METHODS ====================

  static Future<void> requestFollow(String currentUserId, String targetUserId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final targetUserRef = _firestore.collection('users').doc(targetUserId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final targetUserDoc = await transaction.get(targetUserRef);

        if (!currentUserDoc.exists || !targetUserDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final targetUserData = targetUserDoc.data()!;

        List<String> currentSentRequests = List<String>.from(currentUserData['sentRequests'] ?? []);
        List<String> targetPendingRequests = List<String>.from(targetUserData['pendingRequests'] ?? []);

        if (!currentSentRequests.contains(targetUserId)) {
          currentSentRequests.add(targetUserId);
          transaction.update(currentUserRef, {
            'sentRequests': currentSentRequests,
          });
        }

        if (!targetPendingRequests.contains(currentUserId)) {
          targetPendingRequests.add(currentUserId);
          transaction.update(targetUserRef, {
            'pendingRequests': targetPendingRequests,
            'requestsSeen': false,
          });

          final currentUserName = currentUserData['username'] ?? '';
          final currentUserHandle = currentUserData['handle'] ?? '';

          await NotificationService.createNotification(
            userId: targetUserId,
            type: 'follow_request',
            actorId: currentUserId,
            actorName: currentUserName,
            actorHandle: currentUserHandle,
            message: '$currentUserName wants to follow you',
          );
        }
      });
      print('✅ Follow request sent successfully');
    } catch (e) {
      print('❌ Request follow error: $e');
      rethrow;
    }
  }

  static Future<void> approveFollower(String currentUserId, String requesterId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final requesterRef = _firestore.collection('users').doc(requesterId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final requesterDoc = await transaction.get(requesterRef);

        if (!currentUserDoc.exists || !requesterDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final requesterData = requesterDoc.data()!;

        List<String> currentPendingRequests = List<String>.from(currentUserData['pendingRequests'] ?? []);
        List<String> currentApprovedFollowers = List<String>.from(currentUserData['approvedFollowers'] ?? []);
        List<String> currentFollowersList = List<String>.from(currentUserData['followersList'] ?? []);
        List<String> requesterFollowingList = List<String>.from(requesterData['followingList'] ?? []);
        List<String> requesterSentRequests = List<String>.from(requesterData['sentRequests'] ?? []);

        if (currentPendingRequests.contains(requesterId)) {
          currentPendingRequests.remove(requesterId);

          if (!currentApprovedFollowers.contains(requesterId)) {
            currentApprovedFollowers.add(requesterId);
          }

          if (!currentFollowersList.contains(requesterId)) {
            currentFollowersList.add(requesterId);
          }

          if (!requesterFollowingList.contains(currentUserId)) {
            requesterFollowingList.add(currentUserId);
          }

          if (requesterSentRequests.contains(currentUserId)) {
            requesterSentRequests.remove(currentUserId);
          }

          transaction.update(currentUserRef, {
            'pendingRequests': currentPendingRequests,
            'approvedFollowers': currentApprovedFollowers,
            'followersList': currentFollowersList,
            'followers': currentFollowersList.length,
          });

          transaction.update(requesterRef, {
            'followingList': requesterFollowingList,
            'following': requesterFollowingList.length,
            'sentRequests': requesterSentRequests,
          });

          final currentUserName = currentUserData['username'] ?? '';
          final currentUserHandle = currentUserData['handle'] ?? '';

          await NotificationService.createNotification(
            userId: requesterId,
            type: 'follow_approved',
            actorId: currentUserId,
            actorName: currentUserName,
            actorHandle: currentUserHandle,
            message: '$currentUserName accepted your follow request',
          );
        }
      });
      print('✅ Approved follower: $requesterId');
    } catch (e) {
      print('❌ Approve follower error: $e');
      rethrow;
    }
  }

  static Future<void> rejectFollower(String currentUserId, String requesterId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final requesterRef = _firestore.collection('users').doc(requesterId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final requesterDoc = await transaction.get(requesterRef);

        if (!currentUserDoc.exists || !requesterDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final requesterData = requesterDoc.data()!;

        List<String> currentPendingRequests = List<String>.from(currentUserData['pendingRequests'] ?? []);
        List<String> requesterSentRequests = List<String>.from(requesterData['sentRequests'] ?? []);

        if (currentPendingRequests.contains(requesterId)) {
          currentPendingRequests.remove(requesterId);
          requesterSentRequests.remove(currentUserId);

          transaction.update(currentUserRef, {
            'pendingRequests': currentPendingRequests,
          });

          transaction.update(requesterRef, {
            'sentRequests': requesterSentRequests,
          });
        }
      });
      print('✅ Rejected follower: $requesterId');
    } catch (e) {
      print('❌ Reject follower error: $e');
      rethrow;
    }
  }

  static Future<void> removeFollower(String currentUserId, String followerId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final followerRef = _firestore.collection('users').doc(followerId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final followerDoc = await transaction.get(followerRef);

        if (!currentUserDoc.exists || !followerDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final followerData = followerDoc.data()!;

        List<String> currentApprovedFollowers = List<String>.from(currentUserData['approvedFollowers'] ?? []);
        List<String> currentFollowersList = List<String>.from(currentUserData['followersList'] ?? []);
        List<String> followerFollowingList = List<String>.from(followerData['followingList'] ?? []);

        currentApprovedFollowers.remove(followerId);
        currentFollowersList.remove(followerId);
        followerFollowingList.remove(currentUserId);

        transaction.update(currentUserRef, {
          'approvedFollowers': currentApprovedFollowers,
          'followersList': currentFollowersList,
          'followers': currentFollowersList.length,
        });

        transaction.update(followerRef, {
          'followingList': followerFollowingList,
          'following': followerFollowingList.length,
        });
      });
      print('✅ Removed follower: $followerId');
    } catch (e) {
      print('❌ Remove follower error: $e');
      rethrow;
    }
  }

  static Future<void> followUser(String currentUserId, String targetUserId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final targetUserRef = _firestore.collection('users').doc(targetUserId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final targetUserDoc = await transaction.get(targetUserRef);

        if (!currentUserDoc.exists || !targetUserDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final targetUserData = targetUserDoc.data()!;

        List<String> currentFollowingList = List<String>.from(currentUserData['followingList'] ?? []);
        List<String> targetFollowersList = List<String>.from(targetUserData['followersList'] ?? []);

        if (!currentFollowingList.contains(targetUserId)) {
          currentFollowingList.add(targetUserId);
          targetFollowersList.add(currentUserId);

          transaction.update(currentUserRef, {
            'followingList': currentFollowingList,
            'following': currentFollowingList.length,
          });

          transaction.update(targetUserRef, {
            'followersList': targetFollowersList,
            'followers': targetFollowersList.length,
          });

          final currentUserName = currentUserData['username'] ?? '';
          final currentUserHandle = currentUserData['handle'] ?? '';

          await NotificationService.createNotification(
            userId: targetUserId,
            type: 'follow',
            actorId: currentUserId,
            actorName: currentUserName,
            actorHandle: currentUserHandle,
            message: '$currentUserName started following you',
          );
        }
      });
      print('✅ Successfully followed user: $targetUserId');
    } catch (e) {
      print('❌ Follow user error: $e');
      rethrow;
    }
  }

  static Future<void> unfollowUser(String currentUserId, String targetUserId) async {
    final currentUserRef = _firestore.collection('users').doc(currentUserId);
    final targetUserRef = _firestore.collection('users').doc(targetUserId);

    try {
      await _firestore.runTransaction((transaction) async {
        final currentUserDoc = await transaction.get(currentUserRef);
        final targetUserDoc = await transaction.get(targetUserRef);

        if (!currentUserDoc.exists || !targetUserDoc.exists) {
          throw Exception('User document not found');
        }

        final currentUserData = currentUserDoc.data()!;
        final targetUserData = targetUserDoc.data()!;

        List<String> currentFollowingList = List<String>.from(currentUserData['followingList'] ?? []);
        List<String> targetFollowersList = List<String>.from(targetUserData['followersList'] ?? []);
        List<String> targetApprovedFollowers = List<String>.from(targetUserData['approvedFollowers'] ?? []);

        if (currentFollowingList.contains(targetUserId)) {
          currentFollowingList.remove(targetUserId);
          targetFollowersList.remove(currentUserId);
          targetApprovedFollowers.remove(currentUserId);

          transaction.update(currentUserRef, {
            'followingList': currentFollowingList,
            'following': currentFollowingList.length,
          });

          transaction.update(targetUserRef, {
            'followersList': targetFollowersList,
            'followers': targetFollowersList.length,
            'approvedFollowers': targetApprovedFollowers,
          });
        }
      });
      print('✅ Successfully unfollowed user: $targetUserId');
    } catch (e) {
      print('❌ Unfollow user error: $e');
      rethrow;
    }
  }

  // ==================== CHAT METHODS ====================

  static Future<void> sendMessage({
    required String senderId,
    required String senderName,
    required String receiverId,
    required String receiverName,
    required String receiverHandle,
    required String text,
  }) async {
    try {
      print('========== SENDING MESSAGE ==========');
      print('Sender: $senderName ($senderId)');
      print('Receiver: $receiverName ($receiverId)');
      print('Message: $text');

      final timestamp = DateTime.now();
      final messageId = timestamp.millisecondsSinceEpoch.toString();

      final messageData = {
        'id': messageId,
        'senderId': senderId,
        'senderName': senderName,
        'text': text,
        'timestamp': Timestamp.fromDate(timestamp),
        'isRead': false,
      };

      final senderConversationData = {
        'lastMessage': text,
        'lastMessageTime': Timestamp.fromDate(timestamp),
        'lastMessageSenderId': senderId,
        'lastMessageSenderName': senderName,
        'updatedAt': Timestamp.fromDate(timestamp),
      };

      final receiverConversationData = {
        'lastMessage': text,
        'lastMessageTime': Timestamp.fromDate(timestamp),
        'lastMessageSenderId': senderId,
        'lastMessageSenderName': senderName,
        'updatedAt': Timestamp.fromDate(timestamp),
        'hasUnread': true,
      };

      await _firestore
          .collection('chats')
          .doc(senderId)
          .collection('conversations')
          .doc(receiverId)
          .collection('messages')
          .doc(messageId)
          .set(messageData);
      print('✅ Sender message written');

      await _firestore
          .collection('chats')
          .doc(receiverId)
          .collection('conversations')
          .doc(senderId)
          .collection('messages')
          .doc(messageId)
          .set(messageData);
      print('✅ Receiver message written');

      await _firestore
          .collection('chats')
          .doc(senderId)
          .collection('conversations')
          .doc(receiverId)
          .set(senderConversationData, SetOptions(merge: true));
      print('✅ Sender conversation updated');

      await _firestore
          .collection('chats')
          .doc(receiverId)
          .collection('conversations')
          .doc(senderId)
          .set(receiverConversationData, SetOptions(merge: true));
      print('✅ Receiver conversation updated with unread flag');

      print('✅✅✅ MESSAGE SENT SUCCESSFULLY! ✅✅✅');

    } catch (e) {
      print('❌❌❌ SEND MESSAGE ERROR: $e');
      if (e is FirebaseException) {
        print('Error code: ${e.code}');
        print('Error message: ${e.message}');
      }
      rethrow;
    }
  }

  static Stream<List<ChatMessage>> getMessages(String userId, String otherUserId) {
    return _firestore
        .collection('chats')
        .doc(userId)
        .collection('conversations')
        .doc(otherUserId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return ChatMessage(
          id: data['id'] ?? doc.id,
          senderId: data['senderId'] ?? '',
          senderName: data['senderName'] ?? '',
          text: data['text'] ?? '',
          timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isRead: data['isRead'] ?? false,
        );
      }).toList();
    });
  }

  static Stream<List<ChatConversation>> getConversationsStreamOptimized(String userId) {
    return _firestore
        .collection('chats')
        .doc(userId)
        .collection('conversations')
        .orderBy('updatedAt', descending: true)
        .limit(50)
        .snapshots()
        .asyncMap((snapshot) async {
      try {
        final List<ChatConversation> conversations = [];

        if (snapshot.docs.isEmpty) {
          return conversations;
        }

        final futures = <Future<ChatConversation?>>[];

        for (var doc in snapshot.docs) {
          final data = doc.data();
          final otherUserId = doc.id;

          futures.add(() async {
            try {
              final otherUser = await getUserData(otherUserId);
              if (otherUser == null) return null;

              ChatMessage? lastMessage;

              final lastMessageQuery = await _firestore
                  .collection('chats')
                  .doc(userId)
                  .collection('conversations')
                  .doc(otherUserId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .limit(1)
                  .get();

              if (lastMessageQuery.docs.isNotEmpty) {
                final msgData = lastMessageQuery.docs.first.data();
                lastMessage = ChatMessage(
                  id: msgData['id'] ?? lastMessageQuery.docs.first.id,
                  senderId: msgData['senderId'] ?? '',
                  senderName: msgData['senderName'] ?? '',
                  text: msgData['text'] ?? '',
                  timestamp: (msgData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
                  isRead: msgData['isRead'] ?? false,
                );
              } else if (data['lastMessage'] != null) {
                lastMessage = ChatMessage(
                  id: '',
                  senderId: data['lastMessageSenderId'] ?? '',
                  senderName: data['lastMessageSenderName'] ?? '',
                  text: data['lastMessage'] ?? '',
                  timestamp: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
                  isRead: true,
                );
              }

              return ChatConversation(
                otherUserId: otherUserId,
                otherUserName: otherUser.username,
                otherUserHandle: otherUser.handle,
                messages: [],
                lastMessage: lastMessage,
              );
            } catch (e) {
              print('❌ Error loading conversation with $otherUserId: $e');
              return null;
            }
          }());
        }

        final results = await Future.wait(futures);
        conversations.addAll(results.whereType<ChatConversation>());

        return conversations;
      } catch (e) {
        print('❌ Error in getConversationsStreamOptimized: $e');
        return [];
      }
    });
  }

  static Future<List<ChatConversation>> getConversationsOptimized(String userId) async {
    try {
      final conversationsSnapshot = await _firestore
          .collection('chats')
          .doc(userId)
          .collection('conversations')
          .orderBy('updatedAt', descending: true)
          .limit(50)
          .get();

      if (conversationsSnapshot.docs.isEmpty) {
        return [];
      }

      final List<ChatConversation> conversations = [];

      final futures = <Future<ChatConversation?>>[];

      for (var doc in conversationsSnapshot.docs) {
        final data = doc.data();
        final otherUserId = doc.id;

        futures.add(() async {
          try {
            final otherUser = await getUserData(otherUserId);
            if (otherUser == null) return null;

            final lastMessageQuery = await _firestore
                .collection('chats')
                .doc(userId)
                .collection('conversations')
                .doc(otherUserId)
                .collection('messages')
                .orderBy('timestamp', descending: true)
                .limit(1)
                .get();

            ChatMessage? lastMessage;
            if (lastMessageQuery.docs.isNotEmpty) {
              final msgData = lastMessageQuery.docs.first.data();
              lastMessage = ChatMessage(
                id: msgData['id'] ?? lastMessageQuery.docs.first.id,
                senderId: msgData['senderId'] ?? '',
                senderName: msgData['senderName'] ?? '',
                text: msgData['text'] ?? '',
                timestamp: (msgData['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
                isRead: msgData['isRead'] ?? false,
              );
            } else if (data['lastMessage'] != null) {
              lastMessage = ChatMessage(
                id: '',
                senderId: data['lastMessageSenderId'] ?? '',
                senderName: data['lastMessageSenderName'] ?? '',
                text: data['lastMessage'] ?? '',
                timestamp: (data['lastMessageTime'] as Timestamp?)?.toDate() ?? DateTime.now(),
                isRead: true,
              );
            }

            return ChatConversation(
              otherUserId: otherUserId,
              otherUserName: otherUser.username,
              otherUserHandle: otherUser.handle,
              messages: [],
              lastMessage: lastMessage,
            );
          } catch (e) {
            print('❌ Error loading conversation with $otherUserId: $e');
            return null;
          }
        }());
      }

      final results = await Future.wait(futures);
      conversations.addAll(results.whereType<ChatConversation>());

      return conversations;
    } catch (e) {
      print('❌ Get conversations error: $e');
      return [];
    }
  }

  static Stream<List<ChatConversation>> getConversationsStream(String userId) {
    return getConversationsStreamOptimized(userId);
  }

  static Future<List<ChatConversation>> getConversations(String userId) async {
    return await getConversationsOptimized(userId);
  }

  static Future<void> markAsRead(String userId, String otherUserId) async {
    try {
      final messagesRef = _firestore
          .collection('chats')
          .doc(userId)
          .collection('conversations')
          .doc(otherUserId)
          .collection('messages');

      final unreadMessages = await messagesRef
          .where('senderId', isEqualTo: otherUserId)
          .where('isRead', isEqualTo: false)
          .get();

      final batch = _firestore.batch();
      for (var doc in unreadMessages.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      if (unreadMessages.docs.isNotEmpty) {
        final conversationRef = _firestore
            .collection('chats')
            .doc(userId)
            .collection('conversations')
            .doc(otherUserId);
        batch.update(conversationRef, {'hasUnread': false});

        await batch.commit();
        print('✅ Marked ${unreadMessages.docs.length} messages as read');
      }
    } catch (e) {
      print('❌ Mark as read error: $e');
    }
  }

  static Future<bool> conversationExists(String userId, String otherUserId) async {
    try {
      final doc = await _firestore
          .collection('chats')
          .doc(userId)
          .collection('conversations')
          .doc(otherUserId)
          .get();
      return doc.exists;
    } catch (e) {
      return false;
    }
  }

  static Future<void> createEmptyConversation(String currentUserId, UserModel otherUser) async {
    try {
      final timestamp = DateTime.now();

      final exists = await conversationExists(currentUserId, otherUser.uid);
      if (exists) return;

      final currentUser = await getUserData(currentUserId);
      if (currentUser == null) return;

      final currentUserConversationInfo = {
        'lastMessage': null,
        'lastMessageTime': null,
        'lastMessageSenderId': null,
        'lastMessageSenderName': null,
        'otherUserId': otherUser.uid,
        'otherUserName': otherUser.username,
        'otherUserHandle': otherUser.handle,
        'createdAt': Timestamp.fromDate(timestamp),
        'updatedAt': Timestamp.fromDate(timestamp),
      };

      final otherUserConversationInfo = {
        'lastMessage': null,
        'lastMessageTime': null,
        'lastMessageSenderId': null,
        'lastMessageSenderName': null,
        'otherUserId': currentUserId,
        'otherUserName': currentUser.username,
        'otherUserHandle': currentUser.handle,
        'createdAt': Timestamp.fromDate(timestamp),
        'updatedAt': Timestamp.fromDate(timestamp),
      };

      await _firestore
          .collection('chats')
          .doc(currentUserId)
          .collection('conversations')
          .doc(otherUser.uid)
          .set(currentUserConversationInfo);

      await _firestore
          .collection('chats')
          .doc(otherUser.uid)
          .collection('conversations')
          .doc(currentUserId)
          .set(otherUserConversationInfo);

      print('✅ Empty conversation created with ${otherUser.username}');
    } catch (e) {
      print('❌ Error creating empty conversation: $e');
    }
  }

  static Future<void> deleteConversation(String currentUserId, String otherUserId) async {
    try {
      print('🗑️ Deleting conversation between $currentUserId and $otherUserId');

      final batch = _firestore.batch();

      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(currentUserId)
          .collection('conversations')
          .doc(otherUserId)
          .collection('messages')
          .get();

      for (var doc in messagesSnapshot.docs) {
        batch.delete(doc.reference);
      }

      final conversationRef = _firestore
          .collection('chats')
          .doc(currentUserId)
          .collection('conversations')
          .doc(otherUserId);

      batch.delete(conversationRef);

      await batch.commit();

      print('✅ Conversation deleted successfully for user $currentUserId');
    } catch (e) {
      print('❌ Error deleting conversation: $e');
      rethrow;
    }
  }

  static Future<void> markPendingRequestsAsSeen(String userId) async {
    try {
      await _firestore.collection('users').doc(userId).update({
        'requestsSeen': true,
      });
      print('✅ Marked pending requests as seen for user $userId');
    } catch (e) {
      print('❌ Error marking pending requests as seen: $e');
    }
  }

  static Future<void> debugChatData(String userId) async {
    print('========== CHAT DEBUG FOR USER: $userId ==========');

    final conversationsSnapshot = await _firestore
        .collection('chats')
        .doc(userId)
        .collection('conversations')
        .get();

    print('Total conversations: ${conversationsSnapshot.docs.length}');

    for (var doc in conversationsSnapshot.docs) {
      final data = doc.data();
      print('Conversation with: ${data['otherUserName']} (${doc.id})');
      print('  - Last message: ${data['lastMessage']}');
      print('  - Has unread: ${data['hasUnread']}');

      final messagesSnapshot = await _firestore
          .collection('chats')
          .doc(userId)
          .collection('conversations')
          .doc(doc.id)
          .collection('messages')
          .get();

      print('  - Messages count: ${messagesSnapshot.docs.length}');
      for (var msgDoc in messagesSnapshot.docs) {
        final msg = msgDoc.data();
        print('    * ${msg['senderName']}: ${msg['text']}');
      }
    }
    print('==========================================');
  }
}