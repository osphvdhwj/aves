import 'dart:convert';
import 'dart:io';

import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/favourite.dart';
import 'package:aves/model/filters/date.dart';
import 'package:aves/locale/aves_locale.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/model/filters/path.dart';
import 'package:aves/model/filters/covered/tag.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/model/settings/settings.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves/widgets/filter_grids/places_page.dart';
import 'package:aves/utils/android_file_utils.dart';
import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Entry point for the expanded, category-based media Collection.
class CollectionHubPage extends StatefulWidget {
  static const routeName = '/collection-hub';

  const CollectionHubPage({super.key});

  @override
  State<CollectionHubPage> createState() => _CollectionHubPageState();
}

class _CollectionHubPageState extends State<CollectionHubPage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Keep specialist library tools (Tags, Countries, States, Folders, etc.)
    // in their existing navigation locations instead of duplicating them here.
    final pinned = <_CollectionCategory>[
      _CollectionCategory('Favorites', 'Your favorite media', Icons.favorite, () => _openFiltered({FavouriteFilter.instance})),
      _CollectionCategory('Videos', 'Your video library', Icons.video_library_outlined, () => _openFiltered({MimeFilter.video})),
    ];
    final sectionCategories = <_CollectionCategory>[
      _CollectionCategory('All media', 'Browse every photo, video and animated image', Icons.photo_library_outlined, _openAllMedia),
      _CollectionCategory('Albums', 'Your albums and groups', Icons.album_outlined, () => _open(const AlbumListPage(initialGroup: null))),
      _CollectionCategory('Pictures', 'Browse still images', Icons.image_outlined, () => _openFiltered({MimeFilter.image})),
      _CollectionCategory('GIFs', 'Browse animated GIF images', Icons.gif_box_outlined, () => _openFiltered({MimeFilter(MimeTypes.gif)})),
      _CollectionCategory('People & Pets', 'People and pets in your photos', Icons.people_alt_outlined, null, available: false),
      _CollectionCategory('Maps & Location', 'Explore photos by place and map location', Icons.place_outlined, () => _open(const PlaceListPage()), idOverride: 'places'),
      _CollectionCategory('Wardrobe', 'Clothing, outfits and accessories', Icons.checkroom, null, available: false),
      _CollectionCategory('Documents', 'Receipts, notes and other documents', Icons.description_outlined, null, available: false),
    ];
    final customCategories = settings.customCollectionCategories
        .map(_CustomCollectionCategory.tryParse)
        .whereType<_CustomCollectionCategory>()
        .toList();
    final customCards = customCategories.map((custom) => _CollectionCategory(
      custom.name,
      'Custom collection · ${custom.kindLabel}',
      Icons.folder_special_outlined,
      () => _openFiltered(custom.filters),
      idOverride: custom.id,
      searchTerms: [...custom.tags, if (custom.folderPath != null) custom.folderPath!],
    )).toList();
    final savedOrder = settings.collectionCategoryOrder;
    _sortCategoriesBySavedOrder(pinned, savedOrder);
    _sortCategoriesBySavedOrder(sectionCategories, savedOrder);
    _sortCategoriesBySavedOrder(customCards, savedOrder);
    final managerCategories = [...pinned, ...sectionCategories, ...customCards];
    final hidden = settings.hiddenCollectionCategories;
    final queryTerms = _query.split(RegExp(r'\s+')).where((term) => term.isNotEmpty).toList();
    bool matches(_CollectionCategory category) {
      if (hidden.contains(category.id)) return false;
      final searchTerms = [
        category.title,
        category.subtitle,
        ...category.searchTerms,
      ].map((term) => term.toLowerCase()).toList();
      return queryTerms.every((queryTerm) =>
          searchTerms.any((term) => term.contains(queryTerm)));
    }
    final visiblePinned = pinned.where(matches).toList();
    final visibleExplore = sectionCategories.where(matches).toList();
    final visibleCustom = customCards.where(matches).toList();

    return AvesScaffold(
      appBar: AppBar(
        title: const Text('Albums'),
        actions: [
          IconButton(
            tooltip: 'Favorites',
            icon: const Icon(Icons.favorite_border),
            onPressed: () => _openFiltered({FavouriteFilter.instance}),
          ),
          IconButton(
            tooltip: 'Create collection',
            icon: const Icon(Icons.add),
            onPressed: _createCustomCategory,
          ),
          IconButton(
            tooltip: 'Customize collections',
            icon: const Icon(Icons.tune),
            onPressed: () => _showCategoryManager(managerCategories),
          ),
        ],
      ),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Find a collection',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty ? null : IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    },
                    icon: const Icon(Icons.clear),
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
          ),
          if (visiblePinned.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _buildSectionHeading(context, 'Pinned', trailing: TextButton.icon(
                onPressed: _createCustomCategory,
                icon: const Icon(Icons.add, size: 18),
                label: const Text('New'),
              )),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 112,
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  children: visiblePinned.map((category) => _buildPinnedCard(context, category)).toList(),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
          ],
          if (visibleExplore.isNotEmpty) ...[
            SliverToBoxAdapter(child: _buildSectionHeading(context, 'Explore')),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.22,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    return _buildSectionCard(context, visibleExplore[index], compact: true);
                  },
                  childCount: visibleExplore.length,
                ),
              ),
            ),
          ],
          if (visibleCustom.isNotEmpty) ...[
            SliverToBoxAdapter(child: _buildSectionHeading(context, 'Other collections', trailing: TextButton(
              onPressed: _createCustomCategory,
              child: const Text('Create'),
            ))),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 220,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.22,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final category = visibleCustom[index];
                    return _buildSectionCard(context, category, compact: true);
                  },
                  childCount: visibleCustom.length,
                ),
              ),
            ),
          ],
          if (visiblePinned.isEmpty && visibleExplore.isEmpty && visibleCustom.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _query.isEmpty ? Icons.visibility_off_outlined : Icons.search_off,
                        size: 40,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _query.isEmpty ? 'No collections are visible' : 'No matching collections',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _query.isEmpty
                            ? 'All collections are hidden. Customize collections to show them again.'
                            : 'Try a different search or clear the current query.',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _query.isEmpty
                            ? () => _showCategoryManager(managerCategories)
                            : () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                        icon: Icon(_query.isEmpty ? Icons.tune : Icons.clear),
                        label: Text(_query.isEmpty ? 'Customize collections' : 'Clear search'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSectionHeading(BuildContext context, String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildPinnedCard(BuildContext context, _CollectionCategory category) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: SizedBox(
        width: 164,
        child: Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: category.onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(category.icon, size: 26),
                  const SizedBox(width: 10),
                  Expanded(child: Text(category.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context, _CollectionCategory category, {bool compact = false}) {
    final theme = Theme.of(context);
    final iconColor = category.available ? theme.colorScheme.primary : theme.disabledColor;
    return SizedBox(
      width: compact ? null : 190,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: category.onTap,
          onLongPress: category.id.startsWith('custom_') ? () => _editCustomCategory(category.id) : null,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer,
                        borderRadius: const BorderRadius.all(Radius.circular(14)),
                      ),
                      alignment: Alignment.center,
                      child: Icon(category.icon, size: 24, color: iconColor),
                    ),
                    const Spacer(),
                    if (category.id.startsWith('custom_'))
                      IconButton(
                        tooltip: 'Edit collection',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _editCustomCategory(category.id),
                        icon: const Icon(Icons.edit_outlined, size: 20),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  category.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Tooltip(
                  message: category.available ? category.subtitle : 'Coming later',
                  child: Text(
                    category.available ? category.subtitle : 'Coming later',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createCustomCategory() async {
    final created = await showDialog<_CustomCollectionCategory>(
      context: context,
      builder: (context) => const _CreateCollectionDialog(),
    );
    if (created == null) return;
    settings.customCollectionCategories = [...settings.customCollectionCategories, created.toJsonString()];
    settings.collectionCategoryOrder = [...settings.collectionCategoryOrder, created.id];
    if (mounted) setState(() {});
  }

  Future<void> _editCustomCategory(String id) async {
    final current = settings.customCollectionCategories
        .map(_CustomCollectionCategory.tryParse)
        .whereType<_CustomCollectionCategory>()
        .firstWhereOrNull((v) => v.id == id);
    if (current == null) return;
    final updated = await showDialog<_CustomCollectionCategory>(
      context: context,
      builder: (context) => _CreateCollectionDialog(initial: current),
    );
    if (updated == null) return;
    settings.customCollectionCategories = settings.customCollectionCategories.map((raw) {
      final item = _CustomCollectionCategory.tryParse(raw);
      return item?.id == id ? updated.toJsonString() : raw;
    }).toList();
    if (mounted) setState(() {});
  }

  Future<void> _showCategoryManager(List<_CollectionCategory> categories) async {
    await showModalBottomSheet<void>(context: context, isScrollControlled: true, builder: (context) => _CollectionCategoryManager(categories: categories));
    if (mounted) setState(() {});
  }

  void _open(Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  void _openAllMedia() {
    _openFiltered({});
  }

  void _openFiltered(Set<CollectionFilter> filters) {
    final source = context.read<CollectionSource>();
    Navigator.of(context).push(CollectionPage.buildMaterialPageRoute(source: source, filters: filters));
  }
}

class _CollectionCategory {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;
  final bool available;
  final String? idOverride;
  final List<String> searchTerms;

  const _CollectionCategory(
    this.title,
    this.subtitle,
    this.icon,
    this.onTap, {
    this.available = true,
    this.idOverride,
    this.searchTerms = const [],
  });

  String get id => idOverride ?? title
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}

void _sortCategoriesBySavedOrder(List<_CollectionCategory> categories, List<String> savedOrder) {
  final originalPositions = {
    for (var i = 0; i < categories.length; i++) categories[i].id: i,
  };
  categories.sort((a, b) {
    final aOrder = savedOrder.indexOf(a.id);
    final bOrder = savedOrder.indexOf(b.id);
    final aRank = aOrder < 0 ? savedOrder.length + originalPositions[a.id]! : aOrder;
    final bRank = bOrder < 0 ? savedOrder.length + originalPositions[b.id]! : bOrder;
    return aRank.compareTo(bRank);
  });
}

class _CollectionCategoryManager extends StatefulWidget {
  final List<_CollectionCategory> categories;
  const _CollectionCategoryManager({required this.categories});
  @override
  State<_CollectionCategoryManager> createState() => _CollectionCategoryManagerState();
}

class _CollectionCategoryManagerState extends State<_CollectionCategoryManager> {
  static const _defaultOrder = [
    'favorites',
    'videos',
    'albums',
    'all_media',
    'pictures',
    'gifs',
    'people_pets',
    'places',
    'wardrobe',
    'documents',
  ];
  late List<_CollectionCategory> _items;
  late Set<String> _hidden;
  @override
  void initState() {
    super.initState();
    _items = List.of(widget.categories);
    _sortCategoriesBySavedOrder(_items, settings.collectionCategoryOrder);
    _hidden = settings.hiddenCollectionCategories;
  }
  void _save() { settings.collectionCategoryOrder = _items.map((v) => v.id).toList(); settings.hiddenCollectionCategories = _hidden; }

  bool get _isAtDefaultConfiguration {
    if (_hidden.isNotEmpty) return false;
    final sortedItems = List<_CollectionCategory>.of(_items);
    final originalPositions = {
      for (var i = 0; i < sortedItems.length; i++) sortedItems[i].id: i,
    };
    sortedItems.sort((a, b) {
      final aIndex = _defaultOrder.indexOf(a.id);
      final bIndex = _defaultOrder.indexOf(b.id);
      final aRank = aIndex < 0 ? _defaultOrder.length : aIndex;
      final bRank = bIndex < 0 ? _defaultOrder.length : bIndex;
      final rankComparison = aRank.compareTo(bRank);
      if (rankComparison != 0) return rankComparison;
      return originalPositions[a.id]!.compareTo(originalPositions[b.id]!);
    });
    return sortedItems.map((item) => item.id).join('|') == _items.map((item) => item.id).join('|');
  }

  Future<void> _reset() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset collections?'),
        content: const Text('This restores the default category order and makes every collection visible again. Your custom collections will be kept.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (shouldReset != true || !mounted) return;
    setState(() {
      // Use the current list so collections deleted in this manager are not
      // accidentally reintroduced by Reset. Custom collections remain after
      // built-ins, preserving their current relative order.
      final originalItems = List<_CollectionCategory>.of(_items);
      final originalPositions = {for (var i = 0; i < originalItems.length; i++) originalItems[i].id: i};
      _items = originalItems..sort((a, b) {
        final aIndex = _defaultOrder.indexOf(a.id);
        final bIndex = _defaultOrder.indexOf(b.id);
        final aRank = aIndex < 0 ? _defaultOrder.length : aIndex;
        final bRank = bIndex < 0 ? _defaultOrder.length : bIndex;
        final rankComparison = aRank.compareTo(bRank);
        if (rankComparison != 0) return rankComparison;
        return originalPositions[a.id]!.compareTo(originalPositions[b.id]!);
      });
      _hidden.clear();
    });
    _save();
  }

  @override
  Widget build(BuildContext context) => SafeArea(child: SizedBox(height: MediaQuery.of(context).size.height * .75, child: Column(children: [
    Padding(padding: const EdgeInsets.all(16), child: Row(children: [Expanded(child: Text('Customize collections', style: Theme.of(context).textTheme.titleLarge)), TextButton(onPressed: _isAtDefaultConfiguration ? null : _reset, child: const Text('Reset')), TextButton(onPressed: () { _save(); Navigator.pop(context); }, child: const Text('Done'))])),
    const Divider(height: 1),
    Expanded(child: ReorderableListView.builder(itemCount: _items.length, onReorder: (oldIndex, newIndex) { setState(() { if (newIndex > oldIndex) newIndex--; final item = _items.removeAt(oldIndex); _items.insert(newIndex, item); }); _save(); }, itemBuilder: (context, index) { final item = _items[index]; return ListTile(
      key: ValueKey(item.id),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.drag_handle),
          const SizedBox(width: 8),
          Icon(item.icon, color: item.available ? Theme.of(context).colorScheme.primary : Theme.of(context).disabledColor),
        ],
      ),
      title: Text(item.title),
      subtitle: Text(item.available ? item.subtitle : '${item.subtitle} · Planned'),
      isThreeLine: false,
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        if (item.id.startsWith('custom_'))
          IconButton(
            tooltip: 'Delete collection',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final shouldDelete = await showDialog<bool>(
                context: context,
                builder: (dialogContext) => AlertDialog(
                  title: const Text('Delete collection?'),
                  content: Text('“${item.title}” will be removed. Your original media files will not be affected.'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(dialogContext, true),
                      child: const Text('Delete'),
                    ),
                  ],
                ),
              );
              if (shouldDelete != true || !mounted) return;
              setState(() { _items.removeAt(index); _hidden.remove(item.id); });
              settings.customCollectionCategories = settings.customCollectionCategories.where((raw) => _CustomCollectionCategory.tryParse(raw)?.id != item.id).toList();
              settings.collectionCategoryOrder = _items.map((v) => v.id).toList();
              settings.hiddenCollectionCategories = _hidden;
            },
          ),
        Switch(
          value: !_hidden.contains(item.id),
          onChanged: (show) {
            setState(() { if (show) { _hidden.remove(item.id); } else { _hidden.add(item.id); } });
            _save();
          },
        ),
      ]),
    ); })),
  ])));
}

class _CustomCollectionCategory {
  final String id;
  final String name;
  final String kind;
  final bool favoritesOnly;
  final DateTime? date;
  final String? folderPath;
  final List<String> tags;

  const _CustomCollectionCategory({
    required this.id,
    required this.name,
    required this.kind,
    this.favoritesOnly = false,
    this.date,
    this.folderPath,
    this.tags = const [],
  });

  static String normalizeName(String value) => value.trim().replaceAll(RegExp(r'\s+'), ' ');

  static List<String> normalizeTags(Iterable<String> values) {
    final seen = <String>{};
    return values
        .map((value) => value.trim())
        .where((value) => value.isNotEmpty && seen.add(value.toLowerCase()))
        .toList();
  }

  String get kindLabel {
    final parts = <String>[
      switch (kind) {
        'images' => 'Images',
        'videos' => 'Videos',
        'gifs' => 'GIFs',
        _ => 'All media',
      },
      if (favoritesOnly || kind == 'favorites') 'Favorites',
      if (date != null) 'Date: ${date!.year}-${date!.month.toString().padLeft(2, '0')}-${date!.day.toString().padLeft(2, '0')}',
      if (folderPath != null && folderPath!.trim().isNotEmpty)
        'Folder: ${folderPath!.split(Platform.pathSeparator).where((part) => part.isNotEmpty).lastOrNull ?? folderPath}',
      if (tags.isNotEmpty)
        'Tags: ${tags.take(2).join(', ')}${tags.length > 2 ? ' +${tags.length - 2}' : ''}',
    ];
    return parts.join(' · ');
  }

  Set<CollectionFilter> get filters {
    final result = <CollectionFilter>{};
    switch (kind) {
      case 'images':
        result.add(MimeFilter.image);
        break;
      case 'videos':
        result.add(MimeFilter.video);
        break;
      case 'gifs':
        result.add(MimeFilter(MimeTypes.gif));
        break;
      case 'all':
      case 'favorites':
        break;
    }
    if (favoritesOnly || kind == 'favorites') result.add(FavouriteFilter.instance);
    if (date != null) result.add(DateFilter(ACalendar.gregorian, DateLevel.ymd, date));
    final path = folderPath?.trim();
    if (path != null && path.isNotEmpty) result.add(PathFilter(path));
    result.addAll(tags.map(TagFilter.new));
    return result;
  }

  String toJsonString() => jsonEncode({
    'id': id,
    'name': name,
    'kind': kind == 'favorites' ? 'all' : kind,
    'favoritesOnly': favoritesOnly || kind == 'favorites',
    if (date != null) 'date': date!.toIso8601String(),
    if (folderPath != null && folderPath!.trim().isNotEmpty) 'folderPath': folderPath!.trim(),
    if (tags.isNotEmpty) 'tags': tags,
  });

  static _CustomCollectionCategory? tryParse(String value) {
    try {
      final map = jsonDecode(value) as Map<String, dynamic>;
      final id = map['id'] as String?;
      final name = map['name'] as String?;
      final kind = map['kind'] as String?;
      if (id == null || id.isEmpty || name == null || kind == null || name.trim().isEmpty) return null;
      if (!const {'all', 'images', 'videos', 'gifs', 'favorites'}.contains(kind)) return null;
      final dateString = map['date'] as String?;
      return _CustomCollectionCategory(
        id: id,
        name: normalizeName(name),
        kind: kind,
        favoritesOnly: map['favoritesOnly'] as bool? ?? kind == 'favorites',
        date: dateString == null ? null : DateTime.tryParse(dateString),
        folderPath: map['folderPath'] as String?,
        tags: normalizeTags((map['tags'] as List<dynamic>? ?? const []).whereType<String>()),
      );
    } catch (_) {
      return null;
    }
  }
}

class _CreateCollectionDialog extends StatefulWidget {
  final _CustomCollectionCategory? initial;
  const _CreateCollectionDialog({this.initial});

  @override
  State<_CreateCollectionDialog> createState() => _CreateCollectionDialogState();
}

class _CreateCollectionDialogState extends State<_CreateCollectionDialog> {
  final _nameController = TextEditingController();
  String _kind = 'all';
  bool _favoritesOnly = false;
  DateTime? _date;
  final _folderController = TextEditingController();
  final _tagsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    if (initial != null) {
      _nameController.text = initial.name;
      _kind = initial.kind == 'favorites' ? 'all' : initial.kind;
      _favoritesOnly = initial.favoritesOnly || initial.kind == 'favorites';
      _date = initial.date;
      _folderController.text = initial.folderPath ?? '';
      _tagsController.text = initial.tags.join(', ');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _folderController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  String? get _nameError {
    final name = _nameController.text.trim();
    if (name.isEmpty) return null;
    final normalizedName = _CustomCollectionCategory.normalizeName(name).toLowerCase();
    const builtInNames = {
      'favorites',
      'videos',
      'all media',
      'albums',
      'pictures',
      'gifs',
      'people & pets',
      'maps & location',
      'wardrobe',
      'documents',
    };
    final duplicateBuiltIn = builtInNames.contains(normalizedName);
    final duplicateCustom = settings.customCollectionCategories
        .map(_CustomCollectionCategory.tryParse)
        .whereType<_CustomCollectionCategory>()
        .any((category) =>
            category.id != widget.initial?.id &&
            _CustomCollectionCategory.normalizeName(category.name).toLowerCase() == normalizedName);
    return duplicateBuiltIn || duplicateCustom
        ? 'This collection name is already in use'
        : null;
  }

  Future<void> _pickFolder() async {
    final selected = await showDialog<String>(
      context: context,
      builder: (context) => _FolderPickerDialog(initialPath: _folderController.text.trim()),
    );
    if (selected != null) {
      setState(() => _folderController.text = selected);
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? now,
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 1),
    );
    if (picked != null) setState(() => _date = DateTime(picked.year, picked.month, picked.day));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.initial == null ? 'Create collection' : 'Edit collection'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _nameController,
            autofocus: true,
            maxLength: 32,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Collection name',
              hintText: 'e.g. Travel videos',
              errorText: _nameError,
            ),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _kind,
            decoration: const InputDecoration(labelText: 'Media type'),
            items: const [
              DropdownMenuItem(value: 'all', child: Text('All media')),
              DropdownMenuItem(value: 'images', child: Text('Images')),
              DropdownMenuItem(value: 'videos', child: Text('Videos')),
              DropdownMenuItem(value: 'gifs', child: Text('GIFs')),
            ],
            onChanged: (value) { if (value != null) setState(() => _kind = value); },
          ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Favorites only'),
            value: _favoritesOnly,
            onChanged: (value) => setState(() => _favoritesOnly = value ?? false),
          ),
          TextField(
            controller: _folderController,
            readOnly: true,
            decoration: InputDecoration(
              labelText: 'Folder',
              hintText: 'Any folder',
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_folderController.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Clear folder',
                      onPressed: () => setState(_folderController.clear),
                      icon: const Icon(Icons.clear),
                    ),
                  IconButton(
                    tooltip: 'Browse folders',
                    onPressed: _pickFolder,
                    icon: const Icon(Icons.folder_open),
                  ),
                ],
              ),
            ),
            onTap: _pickFolder,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _tagsController,
            minLines: 1,
            maxLines: 3,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'Tags', hintText: 'Separate tags with commas or new lines'),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Date taken'),
            subtitle: Text(_date == null ? 'Any date' : MaterialLocalizations.of(context).formatMediumDate(_date!)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_date != null) IconButton(tooltip: 'Clear date', onPressed: () => setState(() => _date = null), icon: const Icon(Icons.clear)),
                IconButton(tooltip: 'Choose date', onPressed: _pickDate, icon: const Icon(Icons.calendar_month)),
              ],
            ),
            onTap: _pickDate,
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: _kind == 'all' && !_favoritesOnly && _folderController.text.isEmpty && _tagsController.text.isEmpty && _date == null
                  ? null
                  : () => setState(() {
                        _kind = 'all';
                        _favoritesOnly = false;
                        _folderController.clear();
                        _tagsController.clear();
                        _date = null;
                      }),
              icon: const Icon(Icons.filter_alt_off),
              label: const Text('Clear filters'),
            ),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      FilledButton(
        onPressed: _nameController.text.trim().isEmpty || _nameError != null ? null : () {
          final id = widget.initial?.id ?? 'custom_' + DateTime.now().microsecondsSinceEpoch.toString();
          Navigator.pop(context, _CustomCollectionCategory(
            id: id,
            name: _CustomCollectionCategory.normalizeName(_nameController.text),
            kind: _kind,
            favoritesOnly: _favoritesOnly,
            date: _date,
            folderPath: _folderController.text.trim().isEmpty ? null : _folderController.text.trim(),
            tags: _CustomCollectionCategory.normalizeTags(_tagsController.text.split(RegExp(r'[,]|\n'))),
          ));
        },
        child: Text(widget.initial == null ? 'Create' : 'Save'),
      ),
    ],
  );
}


class _FolderPickerDialog extends StatefulWidget {
  final String initialPath;

  const _FolderPickerDialog({required this.initialPath});

  @override
  State<_FolderPickerDialog> createState() => _FolderPickerDialogState();
}

class _FolderPickerDialogState extends State<_FolderPickerDialog> {
  late String _path;
  late Future<List<Directory>> _directoriesFuture;
  final Map<String, Future<List<Directory>>> _directoryCache = {};

  List<Directory> get _roots => androidFileUtils.storageVolumes
      .map((volume) => Directory(volume.path))
      .where((directory) => directory.existsSync())
      .toList();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialPath;
    final roots = _roots;
    _path = initial.isNotEmpty && Directory(initial).existsSync()
        ? initial
        : roots.firstOrNull?.path ?? Directory('/storage/emulated/0').path;
    _directoriesFuture = _directoriesFor(_path);
  }

  Future<List<Directory>> _directoriesFor(String path, {bool forceRefresh = false}) {
    if (forceRefresh) _directoryCache.remove(path);
    return _directoryCache.putIfAbsent(path, () async {
      try {
        final result = <Directory>[];
        await for (final entity in Directory(path).list(followLinks: false)) {
          if (entity is Directory) result.add(entity);
        }
        result.sort((a, b) => a.path.toLowerCase().compareTo(b.path.toLowerCase()));
        return result;
      } catch (_) {
        // Do not cache failures: a later retry may succeed after permissions or
        // storage availability change.
        _directoryCache.remove(path);
        rethrow;
      }
    });
  }

  void _navigateTo(String path) {
    setState(() {
      _path = path;
      _directoriesFuture = _directoriesFor(path);
    });
  }

  void _refresh() {
    setState(() => _directoriesFuture = _directoriesFor(_path, forceRefresh: true));
  }

  void _goUp() {
    final parent = Directory(_path).parent.path;
    if (parent != _path) _navigateTo(parent);
  }

  Widget _quickFolderChip(String label, String path) {
    final selected = _path == path;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8, top: 8, bottom: 8),
      child: ActionChip(
        avatar: Icon(selected ? Icons.folder_open : Icons.folder_outlined, size: 18),
        label: Text(label),
        onPressed: selected ? null : () => _navigateTo(path),
      ),
    );
  }

  Widget _buildBreadcrumbs() {
    final storageRoot = _roots.firstWhereOrNull(
      (root) => _path == root.path || _path.startsWith('${root.path}${Platform.pathSeparator}'),
    );
    final rootPath = storageRoot?.path ?? Directory(_path).absolute.path;
    final relativePath = _path.startsWith(rootPath)
        ? _path.substring(rootPath.length)
        : _path;
    final segments = relativePath
        .split(Platform.pathSeparator)
        .where((segment) => segment.isNotEmpty)
        .toList();
    var currentPath = rootPath;
    final crumbs = <Widget>[
      TextButton(
        onPressed: currentPath == _path ? null : () => _navigateTo(rootPath),
        child: const Text('Storage'),
      ),
    ];
    for (final segment in segments) {
      currentPath = currentPath.endsWith(Platform.pathSeparator)
          ? '$currentPath$segment'
          : '$currentPath${Platform.pathSeparator}$segment';
      final targetPath = currentPath;
      crumbs
        ..add(const Icon(Icons.chevron_right, size: 18))
        ..add(TextButton(
          onPressed: targetPath == _path ? null : () => _navigateTo(targetPath),
          child: Text(segment, maxLines: 1, overflow: TextOverflow.ellipsis),
        ));
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(mainAxisSize: MainAxisSize.min, children: crumbs),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roots = _roots;
    final parentPath = Directory(_path).parent.path;
    final downloadsPath = Directory(androidFileUtils.primaryStorage).uri.resolve('Download/').toFilePath();
    return AlertDialog(
      title: const Text('Choose folder'),
      content: SizedBox(
        width: 420,
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Parent folder',
                  onPressed: parentPath == _path ? null : _goUp,
                  icon: const Icon(Icons.arrow_upward),
                ),
                Expanded(child: _buildBreadcrumbs()),
                IconButton(
                  tooltip: 'Refresh folders',
                  onPressed: _refresh,
                  icon: const Icon(Icons.refresh),
                ),
                if (roots.length > 1)
                  PopupMenuButton<String>(
                    tooltip: 'Storage locations',
                    icon: const Icon(Icons.storage),
                    onSelected: _navigateTo,
                    itemBuilder: (context) => roots
                        .map((root) => PopupMenuItem<String>(
                              value: root.path,
                              child: Text(root.path, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                  ),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (Directory(androidFileUtils.dcimPath).existsSync())
                      _quickFolderChip('DCIM', androidFileUtils.dcimPath),
                    if (Directory(androidFileUtils.picturesPath).existsSync())
                      _quickFolderChip('Pictures', androidFileUtils.picturesPath),
                    if (Directory(androidFileUtils.moviesPath).existsSync())
                      _quickFolderChip('Movies', androidFileUtils.moviesPath),
                    if (Directory(downloadsPath).existsSync())
                      _quickFolderChip('Downloads', downloadsPath),
                  ],
                ),
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: FutureBuilder<List<Directory>>(
                future: _directoriesFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.folder_off_outlined),
                          const SizedBox(height: 8),
                          const Text('Cannot read this folder. Check storage access.'),
                          TextButton.icon(
                            onPressed: _refresh,
                            icon: const Icon(Icons.refresh),
                            label: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  final directories = snapshot.data ?? const <Directory>[];
                  if (directories.isEmpty) {
                    return const Center(child: Text('No subfolders'));
                  }
                  return ListView.builder(
                    itemCount: directories.length,
                    itemBuilder: (context, index) {
                      final directory = directories[index];
                      final name = directory.path.split(Platform.pathSeparator).where((v) => v.isNotEmpty).lastOrNull ?? directory.path;
                      return ListTile(
                        leading: const Icon(Icons.folder_outlined),
                        title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        onTap: () => _navigateTo(directory.path),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(context, ''), child: const Text('Clear')),
        FilledButton(
          onPressed: Directory(_path).existsSync()
              ? () => Navigator.pop(context, _path)
              : null,
          child: const Text('Select folder'),
        ),
      ],
    );
  }
}
