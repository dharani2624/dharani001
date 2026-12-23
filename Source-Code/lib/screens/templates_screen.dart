import 'package:material_ui/material_ui.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'procedure_detail_screen.dart';

class TemplatesScreen extends StatelessWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const TemplatesScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  @override
  Widget build(BuildContext context) {
    final forms = controller.reference.forms;
    final procedures = controller.procedures;
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          leading: menuLeadingButton(onMenuPressed),
          title: const Text('Templates & Forms'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Official Forms'),
              Tab(text: 'Checklist Templates'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            forms.isEmpty
                ? const EmptyStateView(
                    icon: Icons.description_outlined,
                    title: 'No forms available',
                    message: 'Official form references will appear here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: forms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final form = forms[index];
                      final copyText =
                          '${form.code} — ${form.title}\nDepartment: ${form.department}\nPurpose: ${form.purpose}\nWhere to get: ${form.whereToGet}';
                      return UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                MetaPill(
                                  icon: Icons.description_outlined,
                                  label: form.code,
                                  backgroundColor: scheme.primaryContainer,
                                  foregroundColor: scheme.onPrimaryContainer,
                                ),
                                Text(
                                  form.department,
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              form.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              form.purpose,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                MetaPill(
                                  icon: Icons.place_outlined,
                                  label: form.whereToGet,
                                ),
                                TextButton.icon(
                                  onPressed: () => copyWithSnackbar(
                                    context,
                                    copyText,
                                    message: '${form.code} details copied',
                                  ),
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: const Text('Copy Info'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
            procedures.isEmpty
                ? const EmptyStateView(
                    icon: Icons.checklist_outlined,
                    title: 'No checklist templates',
                    message: 'Procedure checklists will appear here.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: procedures.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final proc = procedures[index];
                      return UrbaniaCard(
                        onTap: () {
                          controller.markProcedureOpened(proc.id);
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProcedureDetailScreen(
                                controller: controller,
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
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                MetaPill(
                                  icon: Icons.checklist_outlined,
                                  label:
                                      '${proc.documents.length} doc${proc.documents.length == 1 ? '' : 's'}',
                                ),
                                TextButton.icon(
                                  onPressed: () => copyWithSnackbar(
                                    context,
                                    proc.toDocumentChecklistText(),
                                    message: 'Checklist template copied',
                                  ),
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: const Text('Copy Checklist'),
                                ),
                                TextButton.icon(
                                  onPressed: () => copyWithSnackbar(
                                    context,
                                    proc.toPlainTextSummary(),
                                    message: 'Full guide summary copied',
                                  ),
                                  icon: const Icon(
                                    Icons.copy_all_outlined,
                                    size: 16,
                                  ),
                                  label: const Text('Copy Summary'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ],
        ),
      ),
    );
  }
}
