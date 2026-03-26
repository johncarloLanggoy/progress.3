// widgets/post_card.dart
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../models/post_model.dart';
import '../services/app_state.dart';
import '../utils/colors.dart';
import '../screens/user_profile_screen.dart';

class PostCard extends StatefulWidget {
  final PostModel post;
  final VoidCallback onLike, onBookmark, onComment;
  const PostCard({
    super.key,
    required this.post,
    required this.onLike,
    required this.onBookmark,
    required this.onComment,
  });

  @override
  State<PostCard> createState() => PostCardState();
}

// Export this class so it can be used in other files
class PostCardState extends State<PostCard> with SingleTickerProviderStateMixin {
  late AnimationController _highlightController;
  bool _isHighlighted = false;
  bool _isLiking = false; // Add this to prevent multiple taps

  @override
  void initState() {
    super.initState();
    _highlightController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
  }

  void highlight() {
    if (!mounted) return;
    setState(() {
      _isHighlighted = true;
    });
    _highlightController.forward();
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (mounted) {
        setState(() {
          _isHighlighted = false;
        });
        _highlightController.reset();
      }
    });
  }

  @override
  void dispose() {
    _highlightController.dispose();
    super.dispose();
  }

  String _fmt(int n) =>
      n >= 1000 ? '${(n / 1000).toStringAsFixed(1)}k' : '$n';

  void _navigateToProfile(BuildContext context) {
    final user = AppState.getUserById(widget.post.userId);
    if (user != null && AppState.currentUser?.uid != widget.post.userId) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => UserProfileScreen(user: user),
        ),
      );
    }
  }

  void _toggleFollow(BuildContext context) {
    final isFollowing = AppState.isFollowing(widget.post.userId);
    final postOwner = AppState.getUserById(widget.post.userId);
    final hasPendingRequest = postOwner?.hasPendingRequest(AppState.currentUser?.uid ?? '') ?? false;

    if (isFollowing) {
      AppState.unfollowUser(widget.post.userId);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BK.card,
          content: Text(
            'Unfollowed ${widget.post.username}',
            style: TextStyle(color: BK.text),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    } else {
      AppState.followUser(widget.post.userId);
      final message = (postOwner?.isPrivate ?? false)
          ? 'Follow request sent to ${widget.post.username}'
          : 'Now following ${widget.post.username}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: BK.card,
          content: Text(
            message,
            style: TextStyle(color: BK.text),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _deletePost(BuildContext context) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: BK.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          'Delete Post',
          style: TextStyle(color: BK.text, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Are you sure you want to delete this post? This action cannot be undone.',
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
        await AppState.deletePost(widget.post.id);
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'Post deleted successfully',
                style: TextStyle(color: BK.success),
              ),
              duration: const Duration(seconds: 2),
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: BK.card,
              content: Text(
                'Failed to delete post: $e',
                style: TextStyle(color: BK.error),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }
  }

  void _handleLike() {
    if (_isLiking) return; // Prevent multiple rapid taps

    setState(() {
      _isLiking = true;
    });

    // Call the onLike callback
    widget.onLike();

    // Reset after a short delay
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _isLiking = false;
        });
      }
    });
  }

  Widget _buildImage(String? imageUrl, String? base64Image) {
    if (base64Image != null && base64Image.isNotEmpty) {
      try {
        String base64String = base64Image;
        if (base64Image.contains(',')) {
          base64String = base64Image.split(',').last;
        }

        return ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
          child: Image.memory(
            base64Decode(base64String),
            height: 220,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 80,
              color: BK.surface,
              child: Center(
                child: Icon(Icons.broken_image, color: BK.sub.withOpacity(0.4)),
              ),
            ),
          ),
        );
      } catch (e) {
        print('Error decoding base64 image: $e');
      }
    }

    if (imageUrl == null || imageUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      child: Image.network(
        imageUrl,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => Container(
          height: 80,
          color: BK.surface,
          child: Center(
            child: Icon(Icons.broken_image, color: BK.sub.withOpacity(0.4)),
          ),
        ),
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            height: 220,
            color: BK.surface,
            child: const Center(
              child: CircularProgressIndicator(),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = AppState.currentUser;
    final postOwner = AppState.getUserById(widget.post.userId);
    final canView = postOwner?.canViewContent(currentUser?.uid) ?? true;
    final color = widget.post.gameColor;
    final isOwnProfile = currentUser?.uid == widget.post.userId;
    final isFollowing = !isOwnProfile && AppState.isFollowing(widget.post.userId);
    final hasPendingRequest = postOwner?.hasPendingRequest(currentUser?.uid ?? '') ?? false;

    final currentUserId = AppState.currentUser?.uid;
    final isLiked = currentUserId != null && widget.post.isLikedBy(currentUserId);
    final isBookmarked = currentUserId != null && widget.post.isBookmarkedBy(currentUserId);

    final hasImage = (widget.post.imageUrl != null && widget.post.imageUrl!.isNotEmpty) ||
        (widget.post.base64Image != null && widget.post.base64Image!.isNotEmpty);

    if (!canView && !isOwnProfile) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: BK.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: BK.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.lock_outline,
                size: 48,
                color: BK.sub.withOpacity(0.5),
              ),
              const SizedBox(height: 12),
              Text(
                'This account is private',
                style: TextStyle(
                  color: BK.text,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Follow @${postOwner?.handle} to see their posts',
                style: TextStyle(
                  color: BK.sub,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: () {
                  final isFollowing = AppState.isFollowing(widget.post.userId);
                  final hasPending = postOwner?.hasPendingRequest(AppState.currentUser?.uid ?? '') ?? false;

                  if (isFollowing) {
                    AppState.unfollowUser(widget.post.userId);
                  } else if (hasPending) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: BK.card,
                        content: Text(
                          'Follow request already pending',
                          style: TextStyle(color: BK.text),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  } else {
                    AppState.followUser(widget.post.userId);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        backgroundColor: BK.card,
                        content: Text(
                          'Follow request sent to ${widget.post.username}',
                          style: TextStyle(color: BK.text),
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [BK.accent, BK.pink],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasPendingRequest ? 'Request Pending' : (isFollowing ? 'Following' : 'Request to Follow'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _highlightController,
      builder: (context, child) {
        final highlightProgress = _highlightController.value;
        final glowColor = BK.accent.withOpacity(0.5 * (1 - highlightProgress));

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: BK.card,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _isHighlighted ? BK.accent : BK.border,
              width: _isHighlighted ? 2 : 1,
            ),
            boxShadow: _isHighlighted ? [
              BoxShadow(
                color: glowColor,
                blurRadius: 20 - (highlightProgress * 15),
                spreadRadius: 2 - (highlightProgress * 1.5),
                offset: const Offset(0, 0),
              ),
            ] : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _navigateToProfile(context),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [color.withOpacity(0.8), color.withOpacity(0.3)],
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(FontAwesomeIcons.solidUser,
                                color: Colors.white, size: 20),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(widget.post.username,
                                  style: TextStyle(
                                      color: BK.text,
                                      fontWeight: FontWeight.bold, fontSize: 14)),
                              Text('${widget.post.handle}  ·  ${widget.post.timeAgo}',
                                  style: TextStyle(color: BK.sub, fontSize: 12)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    if (isOwnProfile)
                      PopupMenuButton<String>(
                        icon: Icon(Icons.more_vert, color: BK.sub, size: 20),
                        color: BK.card,
                        onSelected: (value) async {
                          if (value == 'delete') {
                            await _deletePost(context);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'delete',
                            child: Row(
                              children: [
                                Icon(Icons.delete_outline, size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Delete Post', style: TextStyle(color: Colors.red)),
                              ],
                            ),
                          ),
                        ],
                      )
                    else if (!isOwnProfile)
                      GestureDetector(
                        onTap: () => _toggleFollow(context),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: (isFollowing || hasPendingRequest)
                                ? null
                                : LinearGradient(
                              colors: [BK.accent, BK.pink],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            color: (isFollowing || hasPendingRequest) ? BK.card : null,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isFollowing
                                    ? Icons.check
                                    : (hasPendingRequest
                                    ? Icons.hourglass_empty
                                    : Icons.person_add),
                                color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.white,
                                size: 12,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isFollowing
                                    ? 'Following'
                                    : (hasPendingRequest
                                    ? 'Pending'
                                    : 'Follow'),
                                style: TextStyle(
                                  color: (isFollowing || hasPendingRequest) ? BK.accent : Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (!isOwnProfile && !isFollowing && !hasPendingRequest)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: color.withOpacity(0.3)),
                        ),
                        child: Text(widget.post.game,
                            style: TextStyle(
                                color: color, fontSize: 11, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Text(widget.post.content,
                    style: TextStyle(color: BK.text, fontSize: 14, height: 1.5)),
              ),
              const SizedBox(height: 12),
              if (hasImage)
                _buildImage(widget.post.imageUrl, widget.post.base64Image),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                child: Row(
                  children: [
                    _ActionBtn(
                      icon: isLiked
                          ? FontAwesomeIcons.solidHeart
                          : FontAwesomeIcons.heart,
                      label: _fmt(widget.post.likes),
                      color: isLiked ? BK.pink : BK.sub,
                      onTap: _handleLike, // Use the optimized handler
                    ),
                    const SizedBox(width: 20),
                    _ActionBtn(
                      icon: FontAwesomeIcons.comment,
                      label: _fmt(widget.post.comments),
                      color: BK.sub,
                      onTap: widget.onComment,
                    ),
                    const SizedBox(width: 20),
                    _ActionBtn(
                      icon: FontAwesomeIcons.shareNodes,
                      label: _fmt(widget.post.shares),
                      color: BK.sub,
                      onTap: () {},
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: widget.onBookmark,
                      child: Icon(
                        isBookmarked
                            ? FontAwesomeIcons.solidBookmark
                            : FontAwesomeIcons.bookmark,
                        color: isBookmarked ? BK.accent : BK.sub, size: 18,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600
          ),
        ),
      ],
    ),
  );
}