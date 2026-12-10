import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/comment.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';

/// Comment list + input box shown under an announcement.
class CommentsSection extends StatefulWidget {
  final String announcementId;

  const CommentsSection({super.key, required this.announcementId});

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  final _controller = TextEditingController();

  late final CollectionReference<Map<String, dynamic>> _col = FirebaseFirestore
      .instance
      .collection('announcements')
      .doc(widget.announcementId)
      .collection('comments');

  late final Stream<QuerySnapshot<Map<String, dynamic>>> _stream =
      _col.orderBy('date').snapshots();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    final messenger = ScaffoldMessenger.of(context);
    final auth = context.read<AuthProvider>();
    if (auth.uid == null) return;
    _controller.clear();

    try {
      await _col.add({
        'text': text,
        'authorUid': auth.uid,
        'authorName': auth.displayName,
        'date': Timestamp.fromDate(DateTime.now()),
      });
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not post comment. Try again.')),
      );
    }
  }

  Future<void> _delete(Comment c) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _col.doc(c.id).delete();
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete comment.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _stream,
          builder: (context, snap) {
            if (snap.hasError) {
              return Text("Can't load comments right now.",
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.muted));
            }
            final comments =
                (snap.data?.docs ?? []).map(Comment.fromDoc).toList();

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Comments (${comments.length})',
                    style: textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                if (comments.isEmpty)
                  Text('No comments yet. Be the first!',
                      style: textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted)),
                for (final c in comments)
                  _CommentTile(
                    comment: c,
                    canDelete: auth.isAdmin || c.authorUid == auth.uid,
                    onDelete: () => _delete(c),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                minLines: 1,
                maxLines: 4,
                maxLength: 300,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: const InputDecoration(
                  hintText: 'Write a comment...',
                  counterText: '',
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              style: IconButton.styleFrom(backgroundColor: AppColors.navy),
              tooltip: 'Send',
              onPressed: _send,
              icon: const Icon(Icons.send),
            ),
          ],
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  final Comment comment;
  final bool canDelete;
  final VoidCallback onDelete;

  const _CommentTile({
    required this.comment,
    required this.canDelete,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final name = comment.authorName;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.accent,
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: const TextStyle(
                  color: AppColors.navy, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(TextSpan(children: [
                  TextSpan(
                      text: name,
                      style: textTheme.labelLarge
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  TextSpan(
                      text: '  ${DateFormat('MMM d, h:mm a').format(comment.date)}',
                      style: textTheme.bodySmall
                          ?.copyWith(color: AppColors.muted)),
                ])),
                const SizedBox(height: 4),
                Text(comment.text, style: textTheme.bodyMedium),
              ],
            ),
          ),
          if (canDelete)
            IconButton(
              tooltip: 'Delete comment',
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.close, size: 18),
              onPressed: onDelete,
            ),
        ],
      ),
    );
  }
}
