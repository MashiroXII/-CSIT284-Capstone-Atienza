import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Full-screen error message with a Retry button.
class ErrorView extends StatefulWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorView({super.key, required this.message, required this.onRetry});

  @override
  State<ErrorView> createState() => _ErrorViewState();
}

class _ErrorViewState extends State<ErrorView> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    widget.onRetry();
    // Give the retry a moment so the button visibly reacts.
    await Future.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircleAvatar(
              radius: 36,
              backgroundColor: AppColors.accent,
              child: Icon(Icons.cloud_off_outlined,
                  size: 36, color: AppColors.navy),
            ),
            const SizedBox(height: 20),
            Text("Can't load announcements",
                textAlign: TextAlign.center,
                style: textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(widget.message,
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: AppColors.muted)),
            const SizedBox(height: 24),
            SizedBox(
              width: 200,
              child: FilledButton.icon(
                onPressed: _busy ? null : _retry,
                icon: const Icon(Icons.refresh),
                label: Text(_busy ? 'Retrying...' : 'Try again'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
