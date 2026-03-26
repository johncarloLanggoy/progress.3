// screens/comment_reply_sheet.dart
import 'package:flutter/material.dart';
import '../../services/app_state.dart';
import '../../models/post_model.dart';
import '../../utils/colors.dart';

class CommentReplySheet extends StatefulWidget {
  final PostModel post;
  final CommentModel parentComment;
  final VoidCallback onReplyAdded;
  const CommentReplySheet({
    super.key,
    required this.post,
    required this.parentComment,
    required this.onReplyAdded,
  });

  @override
  State<CommentReplySheet> createState() => _CommentReplySheetState();
}

class _CommentReplySheetState extends State<CommentReplySheet> {
  final _replyCtrl = TextEditingController();
  bool _isLoading = false;

  Future<void> _sendReply() async {
    final replyText = _replyCtrl.text.trim();
    if (replyText.isEmpty || _isLoading) return;

    final user = AppState.currentUser;
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please log in to reply')),
        );
      }
      return;
    }

    setState(() => _isLoading = true);

    try {
      final reply = CommentModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        userId: user.uid,
        username: user.username,
        text: replyText,
        createdAt: DateTime.now(),
      );

      // Add to Firebase
      await AppState.addReply(widget.post.id, widget.parentComment.id, reply);

      // Clear input
      _replyCtrl.clear();

      if (mounted) {
        // Call the callback to refresh the comments sheet
        widget.onReplyAdded();

        // Close the bottom sheet
        Navigator.pop(context);
      }
    } catch (e) {
      print('Error adding reply: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: BK.card,
            content: Text(
              'Failed to add reply: $e',
              style: TextStyle(color: BK.error),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: BK.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [BK.accent, BK.pink],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.reply,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Replying to ${widget.parentComment.username}',
                      style: TextStyle(
                        color: BK.accent,
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      widget.parentComment.text.length > 50
                          ? '${widget.parentComment.text.substring(0, 50)}...'
                          : widget.parentComment.text,
                      style: TextStyle(
                        color: BK.sub,
                        fontSize: 12,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _replyCtrl,
            style: TextStyle(color: BK.text),
            maxLines: 3,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Write your reply...',
              hintStyle: TextStyle(color: BK.sub),
              filled: true,
              fillColor: BK.card,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: BK.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: BK.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: BK.accent),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: BK.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: BK.border),
                    ),
                    child: Center(
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: BK.sub),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: _sendReply,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [BK.accent, BK.pink],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: _isLoading
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                          : Text(
                        'Reply',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}