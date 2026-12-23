import 'package:material_ui/material_ui.dart';
import '../core/utils/formatters.dart';
import '../models/procedure.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';

class ProcedureDetailScreen extends StatefulWidget {
  final UrbaniaController controller;
  final String procedureId;

  const ProcedureDetailScreen({
    super.key,
    required this.controller,
    required this.procedureId,
  });

  @override
  State<ProcedureDetailScreen> createState() => _ProcedureDetailScreenState();
}

class _ProcedureDetailScreenState extends State<ProcedureDetailScreen> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController(
      text: widget.controller.progressFor(widget.procedureId).note,
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickReminder(Procedure proc) async {
    final current = widget.controller.progressFor(proc.id).reminderDate;
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 2)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked == null) return;
    await widget.controller.setReminder(proc.id, picked);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Reminder set for ${AppFormatters.formatShortDate(picked)}',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _confirmReset(Procedure proc) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset progress?'),
        content: const Text(
          'This clears checked steps, documents, notes, and any reminder for this procedure.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.controller.resetProcedureProgress(proc.id);
      _noteController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final proc = widget.controller.procedureById(widget.procedureId);
        if (proc == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Procedure')),
            body: const EmptyStateView(
              icon: Icons.error_outline,
              title: 'Procedure not found',
              message: 'Please return to the directory and select another guide.',
            ),
          );
        }

        final prog = widget.controller.progressFor(proc.id);
        final bookmarked = widget.controller.isBookmarked(proc.id);
        final stepRatio = widget.controller.stepCompletionRatio(proc);
        final scheme = Theme.of(context).colorScheme;

        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(proc.department),
              actions: [
                IconButton(
                  tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
                  onPressed: () => widget.controller.toggleBookmark(proc.id),
                  icon: Icon(
                    bookmarked ? Icons.bookmark : Icons.bookmark_border,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy full summary',
                  onPressed: () => copyWithSnackbar(
                    context,
                    proc.toPlainTextSummary(),
                    message: 'Procedure summary copied',
                  ),
                  icon: const Icon(Icons.copy_all_outlined),
                ),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'complete') {
                      widget.controller.toggleMarkedComplete(proc.id);
                    } else if (value == 'reminder') {
                      _pickReminder(proc);
                    } else if (value == 'reset') {
                      _confirmReset(proc);
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'complete',
                      child: Text(
                        prog.isMarkedComplete
                            ? 'Mark as in progress'
                            : 'Mark as completed',
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'reminder',
                      child: Text('Set target reminder date'),
                    ),
                    const PopupMenuItem(
                      value: 'reset',
                      child: Text('Reset progress'),
                    ),
                  ],
                ),
              ],
            ),
            body: NestedScrollView(
              headerSliverBuilder: (context, innerScrolled) => [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          proc.title,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          proc.summary,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            MetaPill(
                              icon: Icons.schedule_outlined,
                              label: proc.timelineLabel,
                            ),
                            MetaPill(
                              icon: Icons.payments_outlined,
                              label: proc.feeSummary,
                            ),
                            MetaPill(
                              icon: proc.isOnlineAvailable
                                  ? Icons.language_outlined
                                  : Icons.apartment_outlined,
                              label: proc.mode,
                            ),
                            MetaPill(
                              icon: Icons.verified_outlined,
                              label: 'Validity: ${proc.validity}',
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        UrbaniaCard(
                          padding: const EdgeInsets.all(14),
                          color: scheme.primaryContainer.withAlpha(80),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      prog.isMarkedComplete
                                          ? 'Completed'
                                          : '${prog.completedStepIds.length} of ${proc.steps.length} steps completed',
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                                  Text(
                                    '${(stepRatio * 100).round()}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelLarge
                                        ?.copyWith(color: scheme.primary),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: prog.isMarkedComplete ? 1 : stepRatio,
                                  minHeight: 7,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  TextButton.icon(
                                    onPressed: () => _pickReminder(proc),
                                    icon: const Icon(
                                      Icons.event_available_outlined,
                                      size: 18,
                                    ),
                                    label: Text(
                                      prog.reminderDate != null
                                          ? AppFormatters.formatShortDate(
                                              prog.reminderDate!,
                                            )
                                          : 'Add reminder',
                                    ),
                                  ),
                                  if (prog.reminderDate != null)
                                    IconButton(
                                      tooltip: 'Clear reminder',
                                      onPressed: () => widget.controller
                                          .setReminder(proc.id, null),
                                      icon: const Icon(Icons.close, size: 18),
                                    ),
                                  const Spacer(),
                                  TextButton(
                                    onPressed: () => widget.controller
                                        .toggleMarkedComplete(proc.id),
                                    child: Text(
                                      prog.isMarkedComplete
                                          ? 'Reopen'
                                          : 'Mark Done',
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SliverPersistentHeader(
                  pinned: true,
                  delegate: _TabBarDelegate(
                    TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      tabs: [
                        Tab(text: 'Steps'),
                        Tab(text: 'Documents'),
                        Tab(text: 'Fees & Time'),
                        Tab(text: 'Tips & Notes'),
                      ],
                    ),
                  ),
                ),
              ],
              body: TabBarView(
                children: [
                  // STEPS TAB
                  ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: proc.steps.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final step = proc.steps[index];
                      final done = prog.completedStepIds.contains(step.id);
                      return UrbaniaCard(
                        padding: const EdgeInsets.all(12),
                        onTap: () =>
                            widget.controller.toggleStep(proc.id, step.id),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Checkbox(
                              value: done,
                              onChanged: (_) => widget.controller
                                  .toggleStep(proc.id, step.id),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 6),
                                  Text(
                                    'Step ${step.order}: ${step.title}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          decoration: done
                                              ? TextDecoration.lineThrough
                                              : null,
                                        ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    step.description,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodyMedium
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                  const SizedBox(height: 8),
                                  MetaPill(
                                    icon: Icons.place_outlined,
                                    label: step.locationOrPortal,
                                  ),
                                  if (step.tip.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: scheme.secondaryContainer
                                            .withAlpha(110),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.lightbulb_outline,
                                            size: 16,
                                            color: scheme.onSecondaryContainer,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              step.tip,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color: scheme
                                                        .onSecondaryContainer,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),

                  // DOCUMENTS TAB
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${prog.checkedDocumentIds.length} of ${proc.documents.length} documents ready',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => copyWithSnackbar(
                              context,
                              proc.toDocumentChecklistText(),
                              message: 'Document checklist copied',
                            ),
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Copy List'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ...proc.documents.map((doc) {
                        final checked =
                            prog.checkedDocumentIds.contains(doc.id);
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: UrbaniaCard(
                            padding: const EdgeInsets.all(12),
                            onTap: () => widget.controller
                                .toggleDocument(proc.id, doc.id),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Checkbox(
                                  value: checked,
                                  onChanged: (_) => widget.controller
                                      .toggleDocument(proc.id, doc.id),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SizedBox(height: 6),
                                      Text(
                                        doc.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              decoration: checked
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          MetaPill(
                                            icon: Icons.description_outlined,
                                            label: doc.copyType,
                                          ),
                                          MetaPill(
                                            icon: doc.isMandatory
                                                ? Icons.star_outline
                                                : Icons.add_circle_outline,
                                            label: doc.isMandatory
                                                ? 'Mandatory'
                                                : 'Optional',
                                          ),
                                        ],
                                      ),
                                      if (doc.notes.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          doc.notes,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                color: scheme.onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ],
                  ),

                  // FEES & TIME TAB
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Eligibility',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(proc.eligibility),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Expected Timeline',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${proc.timelineLabel} (estimated ${AppFormatters.formatDays(proc.estimatedDays)}). Guide status: ${proc.lastVerified}.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Fee Breakdown',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            ...proc.feeBreakdown.map(
                              (fee) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            fee.label,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          if (fee.notes.isNotEmpty)
                                            Text(
                                              fee.notes,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodySmall
                                                  ?.copyWith(
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Text(
                                      fee.amount,
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelLarge
                                          ?.copyWith(
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // TIPS & NOTES TAB
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (proc.commonMistakes.isNotEmpty) ...[
                        UrbaniaCard(
                          color: scheme.errorContainer.withAlpha(110),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.warning_amber_rounded,
                                    color: scheme.error,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Common Mistakes to Avoid',
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              ...proc.commonMistakes.map(
                                (m) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text('•  '),
                                      Expanded(child: Text(m)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Personal Private Notes',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Save acknowledgment numbers, desk numbers, or missing document reminders—stored locally only.',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _noteController,
                              maxLines: 5,
                              decoration: const InputDecoration(
                                hintText:
                                    'e.g., Application #CR-2026-4812, counter 4...',
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                FilledButton.icon(
                                  onPressed: () async {
                                    await widget.controller.saveNote(
                                      proc.id,
                                      _noteController.text,
                                    );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text('Note saved offline'),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  icon: const Icon(Icons.save_outlined),
                                  label: const Text('Save Note'),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () => copyWithSnackbar(
                                    context,
                                    _noteController.text,
                                    message: 'Note copied',
                                  ),
                                  child: const Text('Copy'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _TabBarDelegate extends SliverPersistentHeaderDelegate {
  final TabBar tabBar;

  const _TabBarDelegate(this.tabBar);

  @override
  double get minExtent => tabBar.preferredSize.height;

  @override
  double get maxExtent => tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: tabBar,
    );
  }

  @override
  bool shouldRebuild(covariant _TabBarDelegate oldDelegate) => false;
}
