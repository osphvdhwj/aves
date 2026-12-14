import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/filters/favourite.dart';
import 'package:aves/model/filters/mime.dart';
import 'package:aves/ref/mime_types.dart';
import 'package:aves/model/source/collection_source.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/common/basic/scaffold.dart';
import 'package:aves/widgets/common/extensions/build_context.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves/widgets/filter_grids/countries_page.dart';
import 'package:aves/widgets/filter_grids/places_page.dart';
import 'package:aves/widgets/filter_grids/tags_page.dart';
import 'package:aves/widgets/filter_grids/states_page.dart';
import 'package:aves/widgets/explorer/page.dart';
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
    final categories = <_CollectionCategory>[
      _CollectionCategory('Albums', 'Your stored and smart albums', AIcons.album, () => _open(const AlbumListPage(initialGroup: null))),
      _CollectionCategory('All media', 'Photos, videos and other supported media', Icons.collections_outlined, _openAllMedia),
      _CollectionCategory('Images', 'Browse all image formats', AIcons.image, () => _openFiltered({MimeFilter.image})),
      _CollectionCategory('Videos', 'Browse all video formats', AIcons.video, () => _openFiltered({MimeFilter.video})),
      _CollectionCategory('GIFs', 'Animated and still GIF files', Icons.gif, () => _openFiltered({MimeFilter(MimeTypes.gif)})),
      _CollectionCategory('Favorites', 'Media you have marked as favorite', Icons.favorite, () => _openFiltered({FavouriteFilter.instance})),
      _CollectionCategory('Places', 'Browse media by places and locations', AIcons.place, () => _open(const PlaceListPage())),
      _CollectionCategory('Countries', 'Explore your library by country', AIcons.country, () => _open(const CountryListPage())),
      _CollectionCategory('States / regions', 'Browse media by state, province or region', AIcons.state, () => _open(StateListPage(countryCodes: context.read<CollectionSource>().sortedCountries.toSet()))),
      _CollectionCategory('Tags', 'Your tags and tag groups', AIcons.tag, () => _open(const TagListPage(initialGroup: null))),
      _CollectionCategory('Folders', 'Browse files and folders', AIcons.explorer, () => _open(const ExplorerPage(path: null))),
      _CollectionCategory('Wardrobe', 'Clothing, outfits and accessories', Icons.checkroom, null, available: false),
      _CollectionCategory('Documents', 'Receipts, notes, IDs, books and more', Icons.description_outlined, null, available: false),
    ];
    final visible = categories.where((v) => v.title.toLowerCase().contains(_query) || v.subtitle.toLowerCase().contains(_query)).toList();

    return AvesScaffold(
      appBar: AppBar(title: Text(context.l10n.albumPageTitle)),
      body: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            sliver: SliverToBoxAdapter(
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search collections',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isEmpty ? null : IconButton(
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
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.35,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final category = visible[index];
                  return Card(
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: category.onTap,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(category.icon, size: 28, color: category.available ? null : Theme.of(context).disabledColor),
                            const SizedBox(height: 12),
                            Text(category.title, style: Theme.of(context).textTheme.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(
                              category.available ? category.subtitle : 'Planned for the smart collection system',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: visible.length,
              ),
            ),
          ),
        ],
      ),
    );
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

  const _CollectionCategory(this.title, this.subtitle, this.icon, this.onTap, {this.available = true});
}
