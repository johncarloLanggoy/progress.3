// models/post_model.dart
import 'package:flutter/material.dart';

class CommentModel {
  final String id;
  final String userId;
  final String username;
  final String text;
  final DateTime createdAt;
  int likes;
  Map<String, bool> userLikes;
  List<CommentModel> replies;

  CommentModel({
    required this.id,
    required this.userId,
    required this.username,
    required this.text,
    required this.createdAt,
    this.likes = 0,
    Map<String, bool>? userLikes,
    List<CommentModel>? replies,
  }) : userLikes = userLikes ?? {},
        replies = replies ?? [];

  bool isLikedBy(String userId) {
    return userLikes[userId] ?? false;
  }

  void toggleLike(String userId) {
    if (isLikedBy(userId)) {
      userLikes[userId] = false;
      likes--;
      print('👎 User $userId unliked comment $id');
    } else {
      userLikes[userId] = true;
      likes++;
      print('👍 User $userId liked comment $id');
    }
  }

  void addReply(CommentModel reply) {
    replies.insert(0, reply);
    print('📝 Added reply to comment $id, now has ${replies.length} replies');
    print('📝 Reply ID: ${reply.id}, Reply text: ${reply.text}');
  }

  void deleteReply(String replyId) {
    print('🗑️ Deleting reply $replyId from comment $id');
    replies.removeWhere((r) => r.id == replyId);
    print('📝 Comment $id now has ${replies.length} replies');
  }

  CommentModel? findReply(String replyId) {
    try {
      return replies.firstWhere((r) => r.id == replyId);
    } catch (_) {
      return null;
    }
  }

  // Recursive method to find a reply at any depth
  CommentModel? findReplyDeep(String replyId) {
    for (var reply in replies) {
      if (reply.id == replyId) {
        return reply;
      }
      final found = reply.findReplyDeep(replyId);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  // Recursive method to add a reply to a nested reply
  bool addNestedReply(String parentReplyId, CommentModel newReply) {
    for (var reply in replies) {
      if (reply.id == parentReplyId) {
        reply.addReply(newReply);
        return true;
      }
      if (reply.addNestedReply(parentReplyId, newReply)) {
        return true;
      }
    }
    return false;
  }

  // Helper method to count total replies including nested
  int get totalReplyCount {
    int count = replies.length;
    for (var reply in replies) {
      count += reply.totalReplyCount;
    }
    return count;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'text': text,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'likes': likes,
      'userLikes': userLikes,
      'replies': replies.map((r) => r.toMap()).toList(),
    };
  }

  factory CommentModel.fromMap(Map<String, dynamic> map) {
    return CommentModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      text: map['text'] ?? '',
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      likes: map['likes'] ?? 0,
      userLikes: Map<String, bool>.from(map['userLikes'] ?? {}),
      replies: (map['replies'] as List?)?.map((r) => CommentModel.fromMap(r)).toList() ?? [],
    );
  }

  @override
  String toString() {
    return 'Comment(id: $id, username: $username, text: $text, replies: ${replies.length})';
  }
}

class PostModel {
  final String id;
  final String userId;
  final String username;
  final String handle;
  final String game;
  final Color gameColor;
  final String content;
  final String? imageUrl;
  final String? base64Image;
  int likes;
  int comments;
  int shares;
  final DateTime createdAt;
  final List<CommentModel> commentList;

  // User-specific interactions
  Map<String, bool> userLikes = {};
  Map<String, bool> userBookmarks = {};

  // Helper to check if post has base64 image
  bool get hasBase64Image => base64Image != null && base64Image!.isNotEmpty;
  bool get hasImage => (imageUrl != null && imageUrl!.isNotEmpty) || hasBase64Image;

  PostModel({
    required this.id,
    required this.userId,
    required this.username,
    required this.handle,
    required this.game,
    required this.gameColor,
    required this.content,
    this.imageUrl,
    this.base64Image,
    this.likes = 0,
    this.comments = 0,
    this.shares = 0,
    required this.createdAt,
    List<CommentModel>? commentList,
    Map<String, bool>? userLikes,
    Map<String, bool>? userBookmarks,
  }) : commentList = commentList ?? [],
        userLikes = userLikes ?? {},
        userBookmarks = userBookmarks ?? {};

  // Helper method to count all comments (including nested replies)
  int get totalCommentCount {
    int count = commentList.length;
    for (var comment in commentList) {
      count += comment.totalReplyCount;
    }
    return count;
  }

  bool isLikedBy(String userId) {
    return userLikes[userId] ?? false;
  }

  bool isBookmarkedBy(String userId) {
    return userBookmarks[userId] ?? false;
  }

  void toggleLike(String userId) {
    final currentlyLiked = userLikes[userId] ?? false;
    if (currentlyLiked) {
      userLikes[userId] = false;
      likes--;
      print('👎 User $userId unliked post $id');
    } else {
      userLikes[userId] = true;
      likes++;
      print('👍 User $userId liked post $id');
    }
  }

  void toggleBookmark(String userId) {
    final currentlyBookmarked = userBookmarks[userId] ?? false;
    userBookmarks[userId] = !currentlyBookmarked;
    print('📑 User $userId ${currentlyBookmarked ? 'unbookmarked' : 'bookmarked'} post $id');
  }

  void addComment(CommentModel comment) {
    commentList.insert(0, comment);
    // Update total comments count
    comments = totalCommentCount;
    print('💬 Added comment to post $id by ${comment.username}, now has $comments total comments');
  }

  void deleteComment(String commentId) {
    print('🗑️ Deleting comment $commentId from post $id');
    commentList.removeWhere((c) => c.id == commentId);
    // Update total comments count
    comments = totalCommentCount;
    print('📝 Post $id now has $comments total comments');
  }

  CommentModel? findComment(String commentId) {
    try {
      return commentList.firstWhere((c) => c.id == commentId);
    } catch (_) {
      return null;
    }
  }

  // Find a reply at any depth in the comment tree
  CommentModel? findReplyDeep(String replyId) {
    for (var comment in commentList) {
      final found = comment.findReplyDeep(replyId);
      if (found != null) {
        return found;
      }
    }
    return null;
  }

  // Add a reply to a specific comment
  bool addReplyToComment(String commentId, CommentModel reply) {
    for (var comment in commentList) {
      if (comment.id == commentId) {
        comment.addReply(reply);
        // Update total comments count
        comments = totalCommentCount;
        print('✅ Reply added to comment $commentId, total comments now: $comments');
        return true;
      }
    }
    print('❌ Comment $commentId not found');
    return false;
  }

  // Add a nested reply (reply to a reply)
  bool addNestedReply(String parentReplyId, CommentModel reply) {
    for (var comment in commentList) {
      if (comment.addNestedReply(parentReplyId, reply)) {
        // Update total comments count
        comments = totalCommentCount;
        print('✅ Nested reply added to reply $parentReplyId, total comments now: $comments');
        return true;
      }
    }
    print('❌ Parent reply $parentReplyId not found');
    return false;
  }

  String get timeAgo {
    final diff = DateTime.now().difference(createdAt);
    if (diff.inSeconds < 60) return '${diff.inSeconds}s ago';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${diff.inDays ~/ 7}w ago';
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'username': username,
      'handle': handle,
      'game': game,
      'gameColor': gameColor.value,
      'content': content,
      'imageUrl': imageUrl,
      'base64Image': base64Image,
      'likes': likes,
      'comments': comments,
      'shares': shares,
      'createdAt': createdAt.millisecondsSinceEpoch,
      'commentList': commentList.map((c) => c.toMap()).toList(),
      'userLikes': userLikes,
      'userBookmarks': userBookmarks,
    };
  }

  factory PostModel.fromMap(Map<String, dynamic> map) {
    return PostModel(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      username: map['username'] ?? '',
      handle: map['handle'] ?? '',
      game: map['game'] ?? '',
      gameColor: Color(map['gameColor'] ?? 0xFF4F8EF7),
      content: map['content'] ?? '',
      imageUrl: map['imageUrl'],
      base64Image: map['base64Image'],
      likes: map['likes'] ?? 0,
      comments: map['comments'] ?? 0,
      shares: map['shares'] ?? 0,
      createdAt: DateTime.fromMillisecondsSinceEpoch(map['createdAt'] ?? 0),
      commentList: (map['commentList'] as List?)?.map((c) => CommentModel.fromMap(c)).toList() ?? [],
      userLikes: Map<String, bool>.from(map['userLikes'] ?? {}),
      userBookmarks: Map<String, bool>.from(map['userBookmarks'] ?? {}),
    );
  }

  @override
  String toString() {
    return 'Post(id: $id, username: $username, comments: $comments)';
  }
}