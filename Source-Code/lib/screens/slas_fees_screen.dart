import 'package:material_ui/material_ui.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'procedure_detail_screen.dart';

class SlasFeesScreen extends StatefulWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const SlasFeesScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  @override
  State<SlasFeesScreen> createState() => _SlasFeesScreenState();
}

class _SlasFeesScreenState extends State<SlasFeesScreen> {
  String _filter = 'All';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final list = widget.controller.procedures.where((proc) {
      switch (_filter) {
        case 'Free Only':
          return proc.isFree;
        case 'Fast (≤7 Days)':
          return proc.estimatedDays <= 7;
        case 'Urgent':
          return proc.isUrgent;
        default:
          return true;
      }
    }).toList()
      ..sort((a, b) => a.estimatedDays.compareTo(b.estimatedDays));

    return Scaffold(
      appBar: AppBar(
        leading: menuLeadingButton(widget.onMenuPressed),
        title: const Text('SLAs & Fees'),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: ['All', 'Free Only', 'Fast (≤7 Days)', 'Urgent']
                  .map(
                    (f) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: _filter == f,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: list.isEmpty
                ? const EmptyStateView(
                    icon: Icons.request_quote_outlined,
                    title: 'No matching SLA records',
                    message: 'Try clearing the filter chip above.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final proc = list[index];
                      return UrbaniaCard(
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
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              proc.department,
                              style: Theme.of(context)
                                  .textTheme
                                  .labelSmall
                                  ?.copyWith(
                                    color: scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              proc.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                MetaPill(
                                  icon: Icons.schedule_outlined,
                                  label: 'SLA: ${proc.timelineLabel}',
                                ),
                                MetaPill(
                                  icon: proc.isFree
                                      ? Icons.check_circle_outline
                                      : Icons.payments_outlined,
                                  label: proc.feeSummary,
                                  foregroundColor: proc.isFree
                                      ? const Color(0xFF1E7E4B)
                                      : null,
                                ),
                                MetaPill(
                                  icon: Icons.verified_outlined,
                                  label: proc.validity,
                                ),
                              ],
                            ),
                            if (proc.feeBreakdown.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              const Divider(),
                              const SizedBox(height: 8),
                              ...proc.feeBreakdown.map(
                                (item) => Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.label,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Text(
                                        item.amount,
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelMedium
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
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
