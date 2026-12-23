import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';

class ReferenceScreen extends StatelessWidget {
  final UrbaniaController controller;
  final VoidCallback? onMenuPressed;

  const ReferenceScreen({
    super.key,
    required this.controller,
    this.onMenuPressed,
  });

  Future<void> _callOrCopy(BuildContext context, String number) async {
    try {
      final ok = await launchUrl(Uri(scheme: 'tel', path: number));
      if (!ok && context.mounted) {
        await copyWithSnackbar(context, number, message: 'Number copied: $number');
      }
    } catch (_) {
      if (!context.mounted) return;
      await copyWithSnackbar(context, number, message: 'Number copied: $number');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ref = controller.reference;
    final scheme = Theme.of(context).colorScheme;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          leading: menuLeadingButton(onMenuPressed),
          title: const Text('Reference Hub'),
          bottom: const TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Helplines'),
              Tab(text: 'FAQs'),
              Tab(text: 'Forms'),
              Tab(text: 'Holidays'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // HELPLINES
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ref.emergencyContacts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final c = ref.emergencyContacts[index];
                final isCritical = c.category == 'Emergency';
                return UrbaniaCard(
                  color: isCritical ? scheme.errorContainer.withAlpha(90) : null,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isCritical
                              ? scheme.errorContainer
                              : scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          isCritical ? Icons.emergency : Icons.support_agent,
                          color: isCritical
                              ? scheme.onErrorContainer
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              c.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${c.number} • ${c.availability}',
                              style: Theme.of(context)
                                  .textTheme
                                  .labelMedium
                                  ?.copyWith(
                                    color: isCritical
                                        ? scheme.error
                                        : scheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              c.description,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Call or copy ${c.number}',
                        onPressed: () => _callOrCopy(context, c.number),
                        icon: const Icon(Icons.call_outlined),
                      ),
                    ],
                  ),
                );
              },
            ),

            // FAQS
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ref.faqs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final faq = ref.faqs[index];
                return UrbaniaCard(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: ExpansionTile(
                    shape: const Border(),
                    title: Text(
                      faq.question,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    subtitle: Text(
                      faq.topic,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                          ),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          faq.answer,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // FORMS
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ref.forms.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final form = ref.forms[index];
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
                                ?.copyWith(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        form.title,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        form.purpose,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Available at: ${form.whereToGet}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // HOLIDAYS
            ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: ref.holidays.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final holiday = ref.holidays[index];
                return UrbaniaCard(
                  child: Row(
                    children: [
                      Container(
                        width: 68,
                        padding: const EdgeInsets.symmetric(
                          vertical: 10,
                          horizontal: 6,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          holiday.dateLabel,
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.labelMedium?.copyWith(
                                    color: scheme.onSecondaryContainer,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              holiday.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              holiday.officeStatus,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                          ],
                        ),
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
