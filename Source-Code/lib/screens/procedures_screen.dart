import 'package:material_ui/material_ui.dart';
import '../models/procedure.dart';
import '../providers/urbania_controller.dart';
import '../widgets/common_widgets.dart';
import 'procedure_detail_screen.dart';
import 'search_screen.dart';

class ProceduresScreen extends StatefulWidget {
  final UrbaniaController controller;
  final String? initialCategoryId;
  final bool showBackButton;
  final VoidCallback? onMenuPressed;

  const ProceduresScreen({
    super.key,
    required this.controller,
    this.initialCategoryId,
    this.showBackButton = false,
    this.onMenuPressed,
  });

  @override
  State<ProceduresScreen> createState() => _ProceduresScreenState();
}

class _ProceduresScreenState extends State<ProceduresScreen> {
  String _selectedCategory = 'all';
  String _selectedFilter = 'All';
  String _sortBy = 'Popular';

  static const _filters = [
    'All',
    'Online',
    'In-Person',
    'Free',
    'Under 7 Days',
    'Urgent',
  ];

  static const _sorts = ['Popular', 'Shortest Time', 'A–Z'];

  @override
  void initState() {
    super.initState();
    if (widget.initialCategoryId != null) {
      _selectedCategory = widget.initialCategoryId!;
    }
  }

  List<Procedure> _filteredProcedures() {
    var list = widget.controller.procedures.where((proc) {
      if (_selectedCategory != 'all' && proc.categoryId != _selectedCategory) {
        return false;
      }
      switch (_selectedFilter) {
        case 'Online':
          return proc.isOnlineAvailable;
        case 'In-Person':
          return proc.isInPersonRequired;
        case 'Free':
          return proc.isFree;
        case 'Under 7 Days':
          return proc.estimatedDays <= 7;
        case 'Urgent':
          return proc.isUrgent;
        default:
          return true;
      }
    }).toList();

    switch (_sortBy) {
      case 'Shortest Time':
        list.sort((a, b) => a.estimatedDays.compareTo(b.estimatedDays));
        break;
      case 'A–Z':
        list.sort((a, b) => a.title.compareTo(b.title));
        break;
      default:
        list.sort((a, b) {
          final pop = (b.isPopular ? 1 : 0) - (a.isPopular ? 1 : 0);
          if (pop != 0) return pop;
          return a.title.compareTo(b.title);
        });
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final results = _filteredProcedures();
    final selectedCatObj = _selectedCategory == 'all'
        ? null
        : widget.controller.categoryById(_selectedCategory);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBackButton,
        leading: widget.showBackButton
            ? null
            : menuLeadingButton(widget.onMenuPressed),
        title: Text(selectedCatObj?.shortName ?? 'Guides'),
        actions: [
          IconButton(
            tooltip: 'Search procedures',
            icon: const Icon(Icons.search),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SearchScreen(controller: widget.controller),
                ),
              );
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            initialValue: _sortBy,
            onSelected: (value) => setState(() => _sortBy = value),
            itemBuilder: (_) => _sorts
                .map(
                  (s) => PopupMenuItem<String>(
                    value: s,
                    child: Text('Sort: $s'),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Category filter bar
          SizedBox(
            height: 46,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All Departments'),
                    selected: _selectedCategory == 'all',
                    onSelected: (_) =>
                        setState(() => _selectedCategory = 'all'),
                  ),
                ),
                ...widget.controller.categories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(cat.shortName),
                      selected: _selectedCategory == cat.id,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = cat.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          // Secondary mode/time/fee filter bar
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: _filters
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(filter),
                        selected: _selectedFilter == filter,
                        onSelected: (_) =>
                            setState(() => _selectedFilter = filter),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Text(
                  '${results.length} ${results.length == 1 ? 'procedure' : 'procedures'} • Sorted by $_sortBy',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: results.isEmpty
                ? EmptyStateView(
                    icon: Icons.filter_alt_off_outlined,
                    title: 'No matching procedures',
                    message:
                        'Try switching departments or clearing the active filter chip.',
                    actionLabel: 'Reset filters',
                    onAction: () => setState(() {
                      _selectedCategory = 'all';
                      _selectedFilter = 'All';
                    }),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: results.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final proc = results[index];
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
