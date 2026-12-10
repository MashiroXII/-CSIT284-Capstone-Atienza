import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcements_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/comments_section.dart';
import '../widgets/favorite_button.dart';
import 'admin_post_screen.dart';

class ActivityDetailScreen extends StatelessWidget {
  final Announcement announcement;

  const ActivityDetailScreen({super.key, required this.announcement});

  Future<void> _confirmDelete(BuildContext context, Announcement a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete announcement?'),
        content: Text('"${a.title}" will be removed for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.urgent)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    context.read<AnnouncementsProvider>().delete(a.id).catchError((_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not delete. Check your connection.')),
      );
    });
    Navigator.pop(context);
    messenger.showSnackBar(const SnackBar(content: Text('Announcement deleted')));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AnnouncementsProvider>();
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    // Use the latest copy so edits show up right away.
    final a = provider.all.firstWhere(
      (x) => x.id == announcement.id,
      orElse: () => announcement,
    );
    final category = provider.categoryOf(a.categoryId);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        actions: [
          if (isAdmin) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AdminPostScreen(existing: a),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _confirmDelete(context, a),
            ),
          ],
          FavoriteButton(announcementId: a.id),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Wrap(
            spacing: 8,
            children: [
              Chip(
                avatar: Icon(category.icon, size: 18, color: AppColors.navy),
                label: Text(category.name),
                backgroundColor: AppColors.accent,
                side: BorderSide.none,
              ),
              if (a.isUrgent)
                Chip(
                  label: const Text('Urgent'),
                  labelStyle: const TextStyle(color: Colors.white),
                  backgroundColor: AppColors.urgent,
                  side: BorderSide.none,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(a.title,
              style: textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            '${a.author} · ${DateFormat('MMMM d, y').format(a.date)}',
            style: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(a.body, style: textTheme.bodyLarge?.copyWith(height: 1.5)),
          ),
          const SizedBox(height: 24),
          CommentsSection(announcementId: a.id),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
