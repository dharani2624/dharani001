import 'package:material_ui/material_ui.dart';
import '../core/constants/app_constants.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'directory_screen.dart';
import 'procedure_detail_screen.dart';

class SearchScreen extends StatefulWidget {
  final UrbaniaController controller;

  const SearchScreen({super.key, required this.controller});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _textController = TextEditingController();
  String _query = '';
  String _typeFilter = 'All';

  static const _types = ['All', 'Procedure', 'Office', 'FAQ', 'Form', 'Emergency'];

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  void _applyQuery(String q) {
    _textController.text = q;
    _textController.selection = TextSelection.fromPosition(
      TextPosition(offset: q.length),
    );
    setState(() => _query = q);
    if (q.trim().length >= 2) {
      widget.controller.addRecentSearch(q);
    }
  }

  IconData _iconForType(String type) {
    switch (type) {
      case 'Procedure':
        return Icons.menu_book_outlined;
      case 'Office':
        return Icons.apartment_outlined;
      case 'FAQ':
        return Icons.help_outline;
      case 'Form':
        return Icons.description_outlined;
      case 'Emergency':
        return Icons.emergency_outlined;
      default:
        return Icons.search;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final hits = widget.controller.searchAll(
          _query,
          filterType: _typeFilter,
        );
        final scheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            titleSpacing: 0,
            title: TextField(
              controller: _textController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (val) => setState(() => _query = val),
              onSubmitted: _applyQuery,
              decoration: InputDecoration(
                hintText: 'Search procedures, forms, offices, FAQs…',
                border: InputBorder.none,
                filled: false,
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _textController.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
              ),
            ),
          ),
          body: Column(
            children: [
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: _types
                      .map(
                        (t) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(t),
                            selected: _typeFilter == t,
                            onSelected: (_) => setState(() => _typeFilter = t),
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _query.trim().isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (widget.controller.recentSearches.isNotEmpty) ...[
                            SectionHeader(
                              title: 'Recent Searches',
                              actionLabel: 'Clear',
                              onAction: widget.controller.clearRecentSearches,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: widget.controller.recentSearches
                                  .map(
                                    (term) => InputChip(
                                      label: Text(term),
                                      onPressed: () => _applyQuery(term),
                                      onDeleted: () => widget.controller
                                          .removeRecentSearch(term),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 22),
                          ],
                          const SectionHeader(title: 'Popular Topics'),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: AppConstants.popularQueries
                                .map(
                                  (term) => ActionChip(
                                    avatar: const Icon(Icons.search, size: 16),
                                    label: Text(term),
                                    onPressed: () => _applyQuery(term),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      )
                    : hits.isEmpty
                        ? EmptyStateView(
                            icon: Icons.search_off_outlined,
                            title: 'No results found',
                            message:
                                'No offline match for "$_query". Try a shorter keyword such as "tax", "water", or "birth".',
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                            itemCount: hits.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final hit = hits[index];
                              return UrbaniaCard(
                                onTap: () {
                                  widget.controller.addRecentSearch(_query);
                                  if (hit.procedureId != null) {
                                    widget.controller.markProcedureOpened(
                                      hit.procedureId!,
                                    );
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => ProcedureDetailScreen(
                                          controller: widget.controller,
                                          procedureId: hit.procedureId!,
                                        ),
                                      ),
                                    );
                                  } else if (hit.type == 'Office') {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) => DirectoryScreen(
                                          controller: widget.controller,
                                        ),
                                      ),
                                    );
                                  } else if (hit.type == 'Form') {
                                    widget.controller
                                        .setTab(UrbaniaController.tabTemplates);
                                    Navigator.of(context).pop();
                                  } else {
                                    widget.controller
                                        .setTab(UrbaniaController.tabReference);
                                    Navigator.of(context).pop();
                                  }
                                },
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(10),
                                      decoration: BoxDecoration(
                                        color: scheme.primaryContainer
                                            .withAlpha(140),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _iconForType(hit.type),
                                        size: 20,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            hit.type.toUpperCase(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .labelSmall
                                                ?.copyWith(
                                                  color: scheme.primary,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            hit.title,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            hit.subtitle,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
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
                                  ],
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
