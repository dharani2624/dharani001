import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../core/utils/formatters.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'directory_screen.dart';
import 'procedure_detail_screen.dart';
import 'procedures_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const HomeScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  void _openProcedure(BuildContext context, String id) {
    final proc = controller.procedureById(id);
    if (proc == null) return;
    controller.markProcedureOpened(id);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProcedureDetailScreen(
          controller: controller,
          procedureId: proc.id,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lastActive = controller.lastActiveProcedure;
    final reminders = controller.upcomingReminders;
    final popular = controller.popularProcedures;

    return Scaffold(
      appBar: AppBar(
        leading: menuLeadingButton(onMenuPressed),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.account_balance,
                size: 20,
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppConstants.appName,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  AppConstants.appSubtitle,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(controller: controller),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Quick Search Bar Trigger
          InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SearchScreen(controller: controller),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: scheme.surfaceContainerHighest.withAlpha(160),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Search procedures, documents, offices, FAQs…',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Hero guidance banner
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [scheme.primary, scheme.tertiary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'City procedures, made simple.',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: scheme.onPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${controller.procedures.length} guided services • ${controller.offices.length} offices • 100% offline-ready',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onPrimary.withAlpha(225),
                      ),
                ),
              ],
            ),
          ),

          // Continue Where You Left Off
          if (lastActive != null) ...[
            const SizedBox(height: 20),
            const SectionHeader(title: 'Continue Where You Left Off'),
            const SizedBox(height: 8),
            UrbaniaCard(
              onTap: () => _openProcedure(context, lastActive.id),
              color: scheme.primaryContainer.withAlpha(90),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.play_circle_outline, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          lastActive.title,
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: controller.stepCompletionRatio(lastActive),
                      minHeight: 7,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${controller.progressFor(lastActive.id).completedStepIds.length} of ${lastActive.steps.length} steps • ${controller.progressFor(lastActive.id).checkedDocumentIds.length} of ${lastActive.documents.length} documents ready',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],

          // Upcoming reminders
          if (reminders.isNotEmpty) ...[
            const SizedBox(height: 20),
            const SectionHeader(title: 'Upcoming Reminders'),
            const SizedBox(height: 8),
            ...reminders.take(2).map(
                  (entry) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: UrbaniaCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      onTap: () => _openProcedure(context, entry.key.id),
                      child: Row(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              entry.key.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                          ),
                          Text(
                            AppFormatters.formatShortDate(entry.value),
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: scheme.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
          ],

          // Quick Actions
          const SizedBox(height: 20),
          const SectionHeader(title: 'Quick Reference'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.emergency_outlined,
                  label: 'Helplines',
                  onTap: () =>
                      controller.setTab(UrbaniaController.tabReference),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.location_on_outlined,
                  label: 'Office Hours',
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            DirectoryScreen(controller: controller),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _QuickActionTile(
                  icon: Icons.receipt_long_outlined,
                  label: 'Property Tax',
                  onTap: () => _openProcedure(context, 'property_tax_payment'),
                ),
              ),
            ],
          ),

          // Service Categories Grid
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Service Categories',
            actionLabel: 'View all',
            onAction: () => controller.setTab(1),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 200,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 1.38,
            ),
            itemCount: controller.categories.length,
            itemBuilder: (context, index) {
              final cat = controller.categories[index];
              final accent = Color(cat.accentColorHex);
              final count = controller.procedureCountForCategory(cat.id);
              return UrbaniaCard(
                padding: const EdgeInsets.all(14),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProceduresScreen(
                        controller: controller,
                        initialCategoryId: cat.id,
                        showBackButton: true,
                      ),
                    ),
                  );
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: accent.withAlpha(32),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        AppConstants.iconForCategory(cat.iconKey),
                        size: 20,
                        color: accent,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cat.shortName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          '$count ${count == 1 ? 'guide' : 'guides'}',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // Popular Procedures
          const SizedBox(height: 22),
          SectionHeader(
            title: 'Popular Procedures',
            actionLabel: 'Browse',
            onAction: () => controller.setTab(1),
          ),
          const SizedBox(height: 8),
          ...popular.map(
            (proc) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: ProcedureListCard(
                procedure: proc,
                isBookmarked: controller.isBookmarked(proc.id),
                progressRatio: controller.stepCompletionRatio(proc),
                onTap: () => _openProcedure(context, proc.id),
                onToggleBookmark: () => controller.toggleBookmark(proc.id),
              ),
            ),
          ),
          const SizedBox(height: 6),
          UrbaniaCard(
            color: scheme.surfaceContainerHighest.withAlpha(110),
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    AppConstants.disclaimerText,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return UrbaniaCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, color: scheme.primary),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
