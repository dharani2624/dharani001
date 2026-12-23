import 'package:material_ui/material_ui.dart';
import '../models/procedure.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'procedure_detail_screen.dart';

class SavedScreen extends StatefulWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const SavedScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  @override
  State<SavedScreen> createState() => _SavedScreenState();
}

class _SavedScreenState extends State<SavedScreen> {
  int _segment = 0; // 0 = In Progress, 1 = Bookmarked, 2 = Completed

  List<Procedure> _items() {
    switch (_segment) {
      case 1:
        return widget.controller.bookmarkedProcedures;
      case 2:
        return widget.controller.completedProcedures;
      default:
        return widget.controller.inProgressProcedures;
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items();
    final emptyMeta = switch (_segment) {
      1 => (
          icon: Icons.bookmark_border,
          title: 'No bookmarked guides yet',
          message:
              'Tap the bookmark icon on any procedure to keep it one tap away.',
        ),
      2 => (
          icon: Icons.task_alt_outlined,
          title: 'No completed procedures yet',
          message:
              'Mark a procedure as done once your municipal request is finished.',
        ),
      _ => (
          icon: Icons.pending_actions_outlined,
          title: 'Nothing in progress',
          message:
              'Check off a step, document, or note inside any guide to track your progress here.',
        ),
    };

    return Scaffold(
      appBar: AppBar(
        leading: menuLeadingButton(widget.onMenuPressed),
        title: const Text('Saved Items'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('Active')),
                  ButtonSegment(value: 1, label: Text('Bookmarked')),
                  ButtonSegment(value: 2, label: Text('Done')),
                ],
                selected: {_segment},
                onSelectionChanged: (sel) =>
                    setState(() => _segment = sel.first),
              ),
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyStateView(
                    icon: emptyMeta.icon,
                    title: emptyMeta.title,
                    message: emptyMeta.message,
                    actionLabel: 'Browse procedures',
                    onAction: () => widget.controller.setTab(1),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final proc = items[index];
                      return ProcedureListCard(
                        procedure: proc,
                        isBookmarked: widget.controller.isBookmarked(proc.id),
                        progressRatio:
                            widget.controller.stepCompletionRatio(proc),
                        onTap: () {
                          widget.controller.markProcedureOpened(proc.id);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProcedureDetailScreen(
                                controller: widget.controller,
                                procedureId: proc.id,
                              ),
                            ),
                          );
                        },
                        onToggleBookmark: () =>
                            widget.controller.toggleBookmark(proc.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
