import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/office.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';

class DirectoryScreen extends StatefulWidget {
  final UrbaniaController controller;

  const DirectoryScreen({super.key, required this.controller});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  String _selectedZone = 'All';
  String _search = '';

  Future<void> _launchUri(Uri uri, String fallbackText) async {
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        await copyWithSnackbar(
          context,
          fallbackText,
          message: 'Copied: $fallbackText',
        );
      }
    } catch (_) {
      if (!mounted) return;
      await copyWithSnackbar(
        context,
        fallbackText,
        message: 'Copied: $fallbackText',
      );
    }
  }

  List<MunicipalOffice> _filtered() {
    final q = _search.trim().toLowerCase();
    return widget.controller.offices.where((office) {
      if (_selectedZone != 'All' && office.zone != _selectedZone) return false;
      if (q.isEmpty) return true;
      final hay = '${office.name} ${office.address} ${office.zone} ${office.services.join(' ')}'
          .toLowerCase();
      return hay.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final zones = <String>{
      'All',
      ...widget.controller.offices.map((o) => o.zone),
    }.toList();
    final offices = _filtered();
    final now = DateTime.now();
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Office Directory'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Filter by ward, zone, or service…',
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: zones
                  .map(
                    (zone) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(zone),
                        selected: _selectedZone == zone,
                        onSelected: (_) => setState(() => _selectedZone = zone),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: offices.isEmpty
                ? const EmptyStateView(
                    icon: Icons.location_off_outlined,
                    title: 'No matching offices',
                    message: 'Try clearing the zone filter or search text.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: offices.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final office = offices[index];
                      final openNow = office.isOpenAt(now);
                      return UrbaniaCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '${office.type} • ${office.zone}',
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
                                        office.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                                MetaPill(
                                  icon: Icons.circle,
                                  label: openNow ? 'Open Now' : 'Closed',
                                  backgroundColor: openNow
                                      ? const Color(0xFF1E7E4B).withAlpha(32)
                                      : scheme.surfaceContainerHighest,
                                  foregroundColor: openNow
                                      ? const Color(0xFF1E7E4B)
                                      : scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.location_on_outlined,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    '${office.address} (${office.landmark})',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.schedule_outlined,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  office.hoursLabel,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: office.services
                                  .map(
                                    (s) => MetaPill(
                                      icon: Icons.check_outlined,
                                      label: s,
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                OutlinedButton.icon(
                                  onPressed: () => _launchUri(
                                    Uri(scheme: 'tel', path: office.phone),
                                    office.phone,
                                  ),
                                  icon: const Icon(Icons.call_outlined, size: 16),
                                  label: const Text('Call'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => _launchUri(
                                    Uri(scheme: 'mailto', path: office.email),
                                    office.email,
                                  ),
                                  icon: const Icon(Icons.email_outlined, size: 16),
                                  label: const Text('Email'),
                                ),
                                OutlinedButton.icon(
                                  onPressed: () => copyWithSnackbar(
                                    context,
                                    office.address,
                                    message: 'Address copied',
                                  ),
                                  icon: const Icon(Icons.copy_outlined, size: 16),
                                  label: const Text('Copy Address'),
                                ),
                              ],
                            ),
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
