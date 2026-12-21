import 'package:flutter/material.dart';
import '../core/constants/app_constants.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';

class SettingsScreen extends StatelessWidget {
  final UrbaniaController controller;

  const SettingsScreen({super.key, required this.controller});

  Future<void> _confirmAction(
    BuildContext context, {
    required String title,
    required String message,
    required Future<void> Function() onConfirm,
  }) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await onConfirm();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Updated'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const SectionHeader(title: 'Appearance'),
              const SizedBox(height: 8),
              UrbaniaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Theme Mode',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('System'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Light'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Dark'),
                          ),
                        ],
                        selected: {controller.themeMode},
                        onSelectionChanged: (sel) =>
                            controller.setThemeMode(sel.first),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Reading Text Size',
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        Text(
                          '${(controller.textScale * 100).round()}%',
                          style: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(color: scheme.primary),
                        ),
                      ],
                    ),
                    Slider(
                      value: controller.textScale,
                      min: 0.9,
                      max: 1.3,
                      divisions: 4,
                      label: '${(controller.textScale * 100).round()}%',
                      onChanged: controller.setTextScale,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'Local Data'),
              const SizedBox(height: 8),
              UrbaniaCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(Icons.history),
                      title: const Text('Clear recent searches'),
                      onTap: () => _confirmAction(
                        context,
                        title: 'Clear recent searches?',
                        message:
                            'Removes all saved search terms from this device.',
                        onConfirm: controller.clearRecentSearches,
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.sticky_note_2_outlined),
                      title: const Text('Clear personal notes'),
                      onTap: () => _confirmAction(
                        context,
                        title: 'Clear personal notes?',
                        message:
                            'Removes private notes attached to every procedure.',
                        onConfirm: controller.clearAllNotes,
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.restart_alt),
                      title: const Text('Reset all progress'),
                      onTap: () => _confirmAction(
                        context,
                        title: 'Reset all progress?',
                        message:
                            'Clears completed steps, checked documents, notes, and reminders.',
                        onConfirm: controller.clearAllProgress,
                      ),
                    ),
                    const Divider(),
                    ListTile(
                      leading: const Icon(Icons.slideshow_outlined),
                      title: const Text('Replay onboarding'),
                      onTap: () {
                        controller.replayOnboarding();
                        Navigator.of(context).popUntil((r) => r.isFirst);
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'About Urbania'),
              const SizedBox(height: 8),
              UrbaniaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${AppConstants.appName} — ${AppConstants.appSubtitle}',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Version ${AppConstants.appVersion} • ${AppConstants.packageId}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 10),
                    const Text(AppConstants.privacyNote),
                    const SizedBox(height: 10),
                    Text(
                      AppConstants.disclaimerText,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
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
