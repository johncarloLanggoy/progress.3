// screens/post_detail_screen.dart
import 'package:flutter/material.dart';
import '../models/post_model.dart';
import '../utils/colors.dart';
import 'comments_sheet.dart';

class PostDetailScreen extends StatefulWidget {
  final PostModel post;
  final String? scrollToCommentId;

  const PostDetailScreen({
    super.key,
    required this.post,
    this.scrollToCommentId,
  });

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  bool _showComments = false;

  @override
  void initState() {
    super.initState();
    // Auto-open comments after the screen is built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openComments();
    });
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      backgroundColor: BK.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => CommentsSheet(
        post: widget.post,
        onChanged: () {},
      ),
    ).then((_) {
      // When comments sheet is closed, go back to previous screen
      if (mounted) {
        Navigator.pop(context);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BK.bg,
      appBar: AppBar(
        backgroundColor: BK.bg,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: BK.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Post',
          style: TextStyle(
            color: BK.text,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Loading post...',
              style: TextStyle(color: BK.sub),
            ),
          ],
        ),
      ),
    );
  }
}