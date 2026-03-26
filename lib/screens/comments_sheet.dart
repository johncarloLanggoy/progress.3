// screens/comments_sheet.dart
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../services/app_state.dart';
import '../../models/post_model.dart';
import '../../utils/colors.dart';
import '../../widgets/shared_widgets.dart';
import 'user_profile_screen.dart';
import 'comment_reply_sheet.dart';

class CommentsSheet extends StatefulWidget {
  final PostModel post;
  final VoidCallback onChanged;
  final String? scrollToCommentId;

  const CommentsSheet({
    super.key,
    required this.post,
    required this.onChanged,
    this.scrollToCommentId,
  });

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final _ctrl = TextEditingController();
  final Map<String, bool> _expandedComments = {};
  final Map<String, bool> _expandedReplies = {};
  bool _isSending = false;
  bool _isLikingComment = false; // Add this to prevent multiple taps
  late Stream<DocumentSnapshot> _postStream;
  final ScrollController _scrollController = ScrollController();
  bool _hasScrolledToComment = false;

  @override
  void initState() {
    super.initState();
    _postStream = FirebaseFirestore.instance
        .collection('posts')
        .doc(widget.post.id)
        .snapshots();

    _updateExpandedState();

    if (widget.scrollToCommentId != null) {
      print('💬 CommentsSheet: Will scroll to comment: ${widget.scrollToCommentId}');
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _scrollToComment(widget.scrollToCommentId!);
      });
    }
  }

  void _scrollToComment(String commentId) {
    if (_hasScrolledToComment) return;

    print('💬 Looking for comment: $commentId');
    print('💬 Total comments: ${widget.post.commentList.length}');

    int commentIndex = -1;
    String? parentCommentId;
    CommentModel? targetComment;
    CommentModel? targetReply;

    for (int i = 0; i < widget.post.commentList.length; i++) {
      final comment = widget.post.commentList[i];

      if (comment.id == commentId) {
        commentIndex = i;
        targetComment = comment;
        print('💬 Found comment at index $i: ${comment.text}');
        break;
      }

      for (var reply in comment.replies) {
        if (reply.id == commentId) {
          commentIndex = i;
          parentCommentId = comment.id;
          targetReply = reply;
          print('💬 Found reply at comment index $i: ${reply.text}');
          break;
        }

        final found = _findNestedReply(reply, commentId);
        if (found != null) {
          commentIndex = i;
          parentCommentId = comment.id;
          targetReply = found;
          print('💬 Found nested reply at comment index $i: ${found.text}');
          break;
        }
      }
      if (commentIndex != -1) break;
    }

    if (commentIndex != -1 && _scrollController.hasClients) {
      _hasScrolledToComment = true;

      if (parentCommentId != null) {
        print('💬 Expanding parent comment: $parentCommentId');
        setState(() {
          _expandedComments[parentCommentId!] = true;
          if (targetReply != null) {
            _expandedReplies[targetReply.id] = true;
          }
        });

        Future.delayed(const Duration(milliseconds: 500), () {
          if (_scrollController.hasClients) {
            final double position = (commentIndex * 200.0).clamp(0.0, _scrollController.position.maxScrollExtent);
            print('💬 Scrolling to position: $position');

            _scrollController.animateTo(
              position,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
            );

            Future.delayed(const Duration(milliseconds: 550), () {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: BK.card,
                    content: Text(
                      '📍 Found your comment!',
                      style: TextStyle(color: BK.success),
                    ),
                    duration: const Duration(milliseconds: 2000),
                  ),
                );
              }
            });
          }
        });
      } else {
        print('💬 Scrolling to top-level comment');
        Future.delayed(const Duration(milliseconds: 200), () {
          if (_scrollController.hasClients) {
            final double position = (commentIndex * 200.0).clamp(0.0, _scrollController.position.maxScrollExtent);
            _scrollController.animateTo(
              position,
              duration: const Duration(milliseconds: 500),
              curve: Curves.easeOut,
            );

            Future.delayed(const Duration(milliseconds: 550), () {
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: BK.card,
                    content: Text(
                      '📍 Found your comment!',
                      style: TextStyle(color: BK.success),
                    ),
                    duration: const Duration(milliseconds: 2000),
                  ),
                );
              }
            });
          }
        });
      }
    } else {
      print('⚠️ Could not find comment with ID: $commentId');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: BK.card,
            content: Text(
              'Comment not found',
              style: TextStyle(color: BK.error),
            ),
            duration: const Duration(milliseconds: 2000),
          ),
        );
      }
    }
  }

  CommentModel? _findNestedReply(CommentModel reply, String targetId) {
    if (reply.id == targetId) return reply;
    for (var nestedReply in reply.replies) {
      final found = _findNestedReply(nestedReply, targetId);
      if (found != null) return found;
    }
    return null;
  }

  void _updateExpandedState() {
    for (var comment in widget.post.commentList) {
      if (comment.replies.isNotEmpty && !_expandedComments.containsKey(comment.id)) {
        _expandedComments[comment.id] = true;
      }
      for (var reply in comment.replies) {
        if (reply.replies.isNotEmpty && !_expandedReplies.containsKey(reply.id)) {
          _expandedReplies[reply.id] = true;
        }
      }
    }
  }

  void _send() async {
    if (_ctrl.text.trim().isEmpty || _isSending) return;

    final user = AppState.currentUser!;
    setState(() {
      _isSending = true;
    });

    final newComment = CommentModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: user.uid,
      username: user.username,
      text: _ctrl.text.trim(),
      createdAt: DateTime.now(),
    );

    _ctrl.clear();

    // Add comment - let the stream update the UI automatically
    await AppState.addComment(widget.post.id, newComment);

    setState(() {
      _isSending = false;
    });

    // Don't call widget.onChanged() - let the stream handle UI updates

    // Scroll to bottom to show new comment
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients && mounted) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _toggleCommentLike(CommentModel comment) async {
    if (_isLikingComment) return; // Prevent multiple rapid taps

    setState(() {
      _isLikingComment = true;
    });

    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId != null) {
      await AppState.toggleCommentLike(widget.post.id, comment.id);
      // Don't call setState here - let the stream update the UI
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isLikingComment = false;
        });
      }
    });
  }

  void _toggleReplyLike(CommentModel reply, CommentModel parentComment) async {
    if (_isLikingComment) return; // Prevent multiple rapid taps

    setState(() {
      _isLikingComment = true;
    });

    final currentUserId = AppState.currentUser?.uid;
    if (currentUserId != null) {
      await AppState.toggleReplyLike(widget.post.id, parentComment.id, reply.id);
      // Don't call setState here - let the stream update the UI
    }

    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isLikingComment = false;
        });
      }
    });
  }

  Future<void> _deleteComment(CommentModel comment, {CommentModel? parentComment}) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BK.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Delete ${parentComment != null ? 'Reply' : 'Comment'}',
          style: TextStyle(color: BK.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete this ${parentComment != null ? 'reply' : 'comment'}?',
          style: TextStyle(color: BK.sub),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: BK.sub)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: BK.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete == true) {
      try {
        await AppState.deleteComment(
            widget.post.id,
            comment.id,
            parentComment?.id
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                '${parentComment != null ? 'Reply' : 'Comment'} deleted',
                style: TextStyle(color: BK.success),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
          // Don't call widget.onChanged() - let the stream handle UI updates
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'Failed to delete: $e',
                style: TextStyle(color: BK.error),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  void _showReplySheet(CommentModel comment, {CommentModel? parentComment}) {
    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CommentReplySheet(
        post: widget.post,
        parentComment: comment,
        onReplyAdded: () {
          // Don't call setState or widget.onChanged here - let the stream handle it
          if (parentComment != null) {
            _expandedReplies[parentComment.id] = true;
            _expandedComments[comment.id] = true;
          } else {
            _expandedComments[comment.id] = true;
          }

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'Reply added!',
                style: TextStyle(color: BK.success),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  void _toggleCommentExpanded(String commentId) {
    setState(() {
      _expandedComments[commentId] = !(_expandedComments[commentId] ?? false);
    });
  }

  void _toggleReplyExpanded(String replyId) {
    setState(() {
      _expandedReplies[replyId] = !(_expandedReplies[replyId] ?? false);
    });
  }

  String _formatTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);

    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return '${diff.inDays ~/ 7}w ago';
  }

  String _formatLikes(int likes) {
    if (likes == 0) return '';
    if (likes >= 1000) return '${(likes / 1000).toStringAsFixed(1)}k';
    return '$likes';
  }

  Widget _buildReplyWidget(CommentModel reply, CommentModel parentComment, {int depth = 0}) {
    final currentUserId = AppState.currentUser?.uid;
    final isOwner = reply.userId == currentUserId;
    final isPostOwner = widget.post.userId == currentUserId;
    final isLiked = currentUserId != null && reply.isLikedBy(currentUserId);
    final likeCount = _formatLikes(reply.likes);
    final isExpanded = _expandedReplies[reply.id] ?? true;
    final hasReplies = reply.replies.isNotEmpty;
    final indent = (depth * 16.0).clamp(0, 48).toDouble();

    return Padding(
      padding: EdgeInsets.only(left: indent, top: 8, bottom: 4),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  final user = AppState.getUserById(reply.userId);
                  if (user != null && user.uid != currentUserId) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(user: user),
                      ),
                    );
                  }
                },
                child: Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BK.accent, BK.pink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 14,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: BK.card.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: BK.border.withOpacity(0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            reply.username,
                            style: TextStyle(
                              color: BK.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _formatTime(reply.createdAt),
                            style: TextStyle(
                              color: BK.sub,
                              fontSize: 9,
                            ),
                          ),
                          if (depth > 0)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: BK.accent.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  'Reply',
                                  style: TextStyle(
                                    color: BK.accent,
                                    fontSize: 8,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reply.text,
                        style: TextStyle(
                          color: BK.text,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _toggleReplyLike(reply, parentComment),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? BK.pink : BK.sub,
                                  size: 12,
                                ),
                                if (likeCount.isNotEmpty) ...[
                                  const SizedBox(width: 3),
                                  Text(
                                    likeCount,
                                    style: TextStyle(
                                      color: isLiked ? BK.pink : BK.sub,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          GestureDetector(
                            onTap: () => _showReplySheet(reply, parentComment: parentComment),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.reply,
                                  color: BK.sub,
                                  size: 12,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Reply',
                                  style: TextStyle(
                                    color: BK.sub,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasReplies)
                            GestureDetector(
                              onTap: () => _toggleReplyExpanded(reply.id),
                              child: Padding(
                                padding: const EdgeInsets.only(left: 12),
                                child: Row(
                                  children: [
                                    Icon(
                                      isExpanded ? Icons.expand_less : Icons.expand_more,
                                      color: BK.sub,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      '${reply.replies.length}',
                                      style: TextStyle(
                                        color: BK.sub,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (isOwner || isPostOwner)
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert, color: BK.sub, size: 14),
                              color: BK.card,
                              onSelected: (value) {
                                if (value == 'delete') {
                                  _deleteComment(reply, parentComment: parentComment);
                                }
                              },
                              itemBuilder: (context) => [
                                if (isOwner)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline, size: 14, color: Colors.red),
                                        SizedBox(width: 6),
                                        Text('Delete', style: TextStyle(color: Colors.red, fontSize: 11)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (hasReplies && isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 20),
              child: Column(
                children: reply.replies.map((nestedReply) =>
                    _buildReplyWidget(nestedReply, parentComment, depth: depth + 1)
                ).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCommentWidget(CommentModel comment) {
    final currentUserId = AppState.currentUser?.uid;
    final isOwner = comment.userId == currentUserId;
    final isPostOwner = widget.post.userId == currentUserId;
    final isLiked = currentUserId != null && comment.isLikedBy(currentUserId);
    final likeCount = _formatLikes(comment.likes);
    final replyCount = comment.replies.length;
    final isExpanded = _expandedComments[comment.id] ?? true;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GestureDetector(
                onTap: () {
                  final user = AppState.getUserById(comment.userId);
                  if (user != null && user.uid != currentUserId) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserProfileScreen(user: user),
                      ),
                    );
                  }
                },
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BK.accent, BK.pink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.person,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: BK.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: BK.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            comment.username,
                            style: TextStyle(
                              color: BK.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _formatTime(comment.createdAt),
                            style: TextStyle(
                              color: BK.sub,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        comment.text,
                        style: TextStyle(
                          color: BK.text,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => _toggleCommentLike(comment),
                            child: Row(
                              children: [
                                Icon(
                                  isLiked ? Icons.favorite : Icons.favorite_border,
                                  color: isLiked ? BK.pink : BK.sub,
                                  size: 16,
                                ),
                                if (likeCount.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    likeCount,
                                    style: TextStyle(
                                      color: isLiked ? BK.pink : BK.sub,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          GestureDetector(
                            onTap: () => _showReplySheet(comment),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.reply,
                                  color: BK.sub,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Reply',
                                  style: TextStyle(
                                    color: BK.sub,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (replyCount > 0)
                            GestureDetector(
                              onTap: () => _toggleCommentExpanded(comment.id),
                              child: Padding(
                                padding: const EdgeInsets.only(left: 20),
                                child: Row(
                                  children: [
                                    Icon(
                                      isExpanded ? Icons.expand_less : Icons.expand_more,
                                      color: BK.sub,
                                      size: 18,
                                    ),
                                    Text(
                                      isExpanded ? 'Hide replies ($replyCount)' : 'Show replies ($replyCount)',
                                      style: TextStyle(
                                        color: BK.sub,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const Spacer(),
                          if (isOwner || isPostOwner)
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert, color: BK.sub, size: 18),
                              color: BK.card,
                              onSelected: (value) {
                                if (value == 'delete') {
                                  _deleteComment(comment);
                                }
                              },
                              itemBuilder: (context) => [
                                if (isOwner)
                                  const PopupMenuItem(
                                    value: 'delete',
                                    child: Row(
                                      children: [
                                        Icon(Icons.delete_outline, size: 16, color: Colors.red),
                                        SizedBox(width: 8),
                                        Text('Delete', style: TextStyle(color: Colors.red)),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (comment.replies.isNotEmpty && isExpanded)
            Padding(
              padding: const EdgeInsets.only(left: 48, top: 8),
              child: Column(
                children: comment.replies.map((reply) =>
                    _buildReplyWidget(reply, comment, depth: 0)
                ).toList(),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (_, ctrl) => StreamBuilder<DocumentSnapshot>(
        stream: _postStream,
        builder: (context, snapshot) {
          if (snapshot.hasData && snapshot.data!.exists) {
            final updatedPost = PostModel.fromMap(snapshot.data!.data() as Map<String, dynamic>);

            // Update the post data without triggering a full rebuild
            widget.post.commentList.clear();
            widget.post.commentList.addAll(updatedPost.commentList);
            widget.post.comments = updatedPost.comments;
            widget.post.likes = updatedPost.likes;
            widget.post.userLikes = updatedPost.userLikes;
            widget.post.userBookmarks = updatedPost.userBookmarks;

            _updateExpandedState();
          }

          return Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: BK.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Comments (${widget.post.comments})',
                style: TextStyle(
                  color: BK.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Divider(color: BK.border, height: 20),
              Expanded(
                child: widget.post.commentList.isEmpty
                    ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.comment, size: 48, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'No comments yet.\nBe the first!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.grey),
                      ),
                    ],
                  ),
                )
                    : ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: widget.post.commentList.length,
                  itemBuilder: (_, i) {
                    final comment = widget.post.commentList[i];
                    return _buildCommentWidget(comment);
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  MediaQuery.of(context).viewInsets.bottom + 16,
                ),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: BK.border)),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [BK.accent, BK.pink],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.person,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _ctrl,
                        style: TextStyle(color: BK.text),
                        onSubmitted: (_) => _send(),
                        decoration: InputDecoration(
                          hintText: 'Add a comment...',
                          hintStyle: TextStyle(color: BK.sub),
                          filled: true,
                          fillColor: BK.card,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(color: BK.border),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(20),
                            borderSide: BorderSide(color: BK.border),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _send,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [BK.accent, BK.pink],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: _isSending
                            ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                            : const Icon(
                          Icons.send,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}