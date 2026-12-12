import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/announcement.dart';
import '../providers/announcements_provider.dart';

/// The single admin screen: a simple text-only form.
/// Pass [existing] to edit a post instead of creating a new one.
class AdminPostScreen extends StatefulWidget {
  final Announcement? existing;

  const AdminPostScreen({super.key, this.existing});

  @override
  State<AdminPostScreen> createState() => _AdminPostScreenState();
}

class _AdminPostScreenState extends State<AdminPostScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _body;
  late String _categoryId;
  late bool _urgent;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _body = TextEditingController(text: e?.body ?? '');
    _categoryId = e?.categoryId ?? 'general';
    _urgent = e?.isUrgent ?? false;
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final provider = context.read<AnnouncementsProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final title = _title.text.trim();
    final body = _body.text.trim();

    final Future<void> saving = _editing
        ? provider.update(widget.existing!.id,
            title: title,
            body: body,
            categoryId: _categoryId,
            isUrgent: _urgent)
        : provider.add(
            title: title,
            body: body,
            categoryId: _categoryId,
            isUrgent: _urgent);

    saving.catchError((_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not save. Check your connection.')),
      );
    });

    Navigator.pop(context);
    messenger.showSnackBar(
      SnackBar(content: Text(_editing ? 'Announcement updated' : 'Announcement posted')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.read<AnnouncementsProvider>().categories;

    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? 'Edit announcement' : 'New announcement'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(hintText: 'Title'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _categoryId,
              decoration: const InputDecoration(),
              items: [
                for (final c in categories)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _categoryId = v ?? _categoryId),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _body,
              maxLines: 8,
              decoration:
                  const InputDecoration(hintText: 'Write the announcement...'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter a message' : null,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mark as urgent'),
              value: _urgent,
              onChanged: (v) => setState(() => _urgent = v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _submit,
              child: Text(_editing ? 'Save changes' : 'Post'),
            ),
          ],
        ),
      ),
    );
  }
}
