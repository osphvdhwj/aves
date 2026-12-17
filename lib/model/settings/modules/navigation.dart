import 'package:aves/model/filters/container/album_group.dart';
import 'package:aves/model/filters/container/dynamic_album.dart';
import 'package:aves/model/filters/filters.dart';
import 'package:aves/model/grouping/common.dart';
import 'package:aves/model/settings/defaults.dart';
import 'package:aves/widgets/collection/collection_page.dart';
import 'package:aves/widgets/explorer/page.dart';
import 'package:aves/widgets/filter_grids/albums_page.dart';
import 'package:aves/widgets/filter_grids/tags_page.dart';
import 'package:aves/widgets/navigation/nav_item.dart';
import 'package:aves_model/aves_model.dart';
import 'package:aves_utils/aves_utils.dart';
import 'package:synchronized/synchronized.dart';

mixin NavigationSettings on SettingsAccess {
  bool get mustBackTwiceToExit => getBool(SettingKeys.mustBackTwiceToExitKey) ?? SettingsDefaults.mustBackTwiceToExit;

  set mustBackTwiceToExit(bool newValue) => set(SettingKeys.mustBackTwiceToExitKey, newValue);

  KeepScreenOn get keepScreenOn => getEnumOrDefault(SettingKeys.keepScreenOnKey, SettingsDefaults.keepScreenOn, KeepScreenOn.values);

  set keepScreenOn(KeepScreenOn newValue) => set(SettingKeys.keepScreenOnKey, newValue.name);

  HomePageSetting get homePage => getEnumOrDefault(SettingKeys.homePageKey, SettingsDefaults.homePage, HomePageSetting.values);

  Set<CollectionFilter> get homeCustomCollection => (getStringList(SettingKeys.homeCustomCollectionKey) ?? []).map(CollectionFilter.fromJson).nonNulls.toSet();

  String? get homeCustomExplorerPath => getString(SettingKeys.homeCustomExplorerPathKey);

  AvesNavItem get homeNavItem {
    switch (homePage) {
      case .collection:
        return AvesNavItem(routeName: CollectionPage.routeName, filters: homeCustomCollection);
      case .albums:
        return const AvesNavItem(routeName: AlbumListPage.routeName);
      case .tags:
        return const AvesNavItem(routeName: TagListPage.routeName);
      case .explorer:
        return AvesNavItem(routeName: ExplorerPage.routeName, path: homeCustomExplorerPath);
    }
  }

  void setHome(
    HomePageSetting homePage, {
    Set<CollectionFilter> customCollection = const {},
    String? customExplorerPath,
  }) {
    set(SettingKeys.homePageKey, homePage.name);
    set(SettingKeys.homeCustomCollectionKey, customCollection.map((filter) => filter.toJsonString()).toList());
    set(SettingKeys.homeCustomExplorerPathKey, customExplorerPath);
  }

  bool get confirmCreateVault => getBool(SettingKeys.confirmCreateVaultKey) ?? SettingsDefaults.confirm;

  set confirmCreateVault(bool newValue) => set(SettingKeys.confirmCreateVaultKey, newValue);

  bool get confirmDeleteForever => getBool(SettingKeys.confirmDeleteForeverKey) ?? SettingsDefaults.confirm;

  set confirmDeleteForever(bool newValue) => set(SettingKeys.confirmDeleteForeverKey, newValue);

  bool get confirmMoveToBin => getBool(SettingKeys.confirmMoveToBinKey) ?? SettingsDefaults.confirm;

  set confirmMoveToBin(bool newValue) => set(SettingKeys.confirmMoveToBinKey, newValue);

  bool get confirmAfterMoveToBin => getBool(SettingKeys.confirmAfterMoveToBinKey) ?? SettingsDefaults.confirm;

  set confirmAfterMoveToBin(bool newValue) => set(SettingKeys.confirmAfterMoveToBinKey, newValue);

  static const _noFilterPlaceholder = '';

  List<CollectionFilter?> get drawerTypeBookmarks => getStringList(SettingKeys.drawerTypeBookmarksKey)?.map((v) => v == _noFilterPlaceholder ? null : CollectionFilter.fromJson(v)).toList() ?? SettingsDefaults.drawerTypeBookmarks;

  set drawerTypeBookmarks(List<CollectionFilter?> newValue) => set(SettingKeys.drawerTypeBookmarksKey, newValue.map((filter) => filter?.toJsonString() ?? _noFilterPlaceholder).toList());

  List<AlbumBaseFilter>? get drawerAlbumBookmarks => getStringList(SettingKeys.drawerAlbumBookmarksKey)?.map(CollectionFilter.fromJson).whereType<AlbumBaseFilter>().toList();

  set drawerAlbumBookmarks(List<AlbumBaseFilter>? newValue) => set(SettingKeys.drawerAlbumBookmarksKey, newValue?.map((filter) => filter.toJsonString()).toList());

  List<String> get drawerPageBookmarks => getStringList(SettingKeys.drawerPageBookmarksKey) ?? SettingsDefaults.drawerPageBookmarks;

  set drawerPageBookmarks(List<String> newValue) => set(SettingKeys.drawerPageBookmarksKey, newValue);

  // The mobile bottom navigation is fixed: Photos, Albums, Search.
  // Ignore previously saved custom actions so upgrades consistently use the fixed layout.
  List<AvesNavItem> get bottomNavigationActions => SettingsDefaults.bottomNavigationActions;

  set bottomNavigationActions(List<AvesNavItem>? newValue) {}

  bool get bottomNavigationDoubleTapScrollToTop => getBool(SettingKeys.bottomNavigationDoubleTapScrollToTopKey) ?? SettingsDefaults.bottomNavigationDoubleTapScrollToTop;

  set bottomNavigationDoubleTapScrollToTop(bool newValue) => set(SettingKeys.bottomNavigationDoubleTapScrollToTopKey, newValue);

  bool get enableBottomNavigationBar => bottomNavigationActions.length >= 2;

  List<String> get collectionCategoryOrder => getStringList(SettingKeys.collectionCategoryOrderKey) ?? const [];

  set collectionCategoryOrder(List<String> value) => set(SettingKeys.collectionCategoryOrderKey, value);

  Set<String> get hiddenCollectionCategories => (getStringList(SettingKeys.hiddenCollectionCategoriesKey) ?? const []).toSet();

  set hiddenCollectionCategories(Set<String> value) => set(SettingKeys.hiddenCollectionCategoriesKey, value.toList());

  List<String> get customCollectionCategories => getStringList(SettingKeys.customCollectionCategoriesKey) ?? const [];

  set customCollectionCategories(List<String> value) => set(SettingKeys.customCollectionCategoriesKey, value);

  // listening

  final _lockForBookmarks = Lock();

  Future<void> updateBookmarkedDynamicAlbums(Map<DynamicAlbumFilter, DynamicAlbumFilter?> changes) async {
    await _lockForBookmarks.synchronized(() async {
      final _bookmarks = drawerAlbumBookmarks;
      bool changed = false;
      if (_bookmarks != null) {
        changes.forEach((oldFilter, newFilter) {
          if (newFilter != null) {
            changed |= _bookmarks.replace(oldFilter, newFilter);
          } else {
            changed |= _bookmarks.remove(oldFilter);
          }
        });
      }
      if (changed) {
        drawerAlbumBookmarks = _bookmarks;
      }
    });
  }

  Future<void> updateBookmarkedGroup(Uri oldGroupUri, Uri newGroupUri) async {
    await _lockForBookmarks.synchronized(() async {
      final _bookmarks = drawerAlbumBookmarks;
      bool changed = false;
      if (_bookmarks != null) {
        final grouping = FilterGrouping.forUri(oldGroupUri);
        if (grouping != null) {
          final oldFilter = grouping.uriToFilter(oldGroupUri);
          final newFilter = grouping.uriToFilter(newGroupUri);
          if (oldFilter is AlbumBaseFilter && newFilter is AlbumBaseFilter) {
            changed |= _bookmarks.replace(oldFilter, newFilter);
          }
        }
      }
      if (changed) {
        drawerAlbumBookmarks = _bookmarks;
      }
    });
  }
}
