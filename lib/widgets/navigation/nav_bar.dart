import 'package:aves/model/settings/settings.dart';
import 'package:aves/model/source/collection_lens.dart';
import 'package:aves/theme/durations.dart';
import 'package:aves/widgets/navigation/nav_item.dart';
import 'package:aves/widgets/navigation/nav_item_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const NavBarContent({
  super.key,
  // collection loaded in the `CollectionPage`, if any
  final CollectionLens? collection,
}) extends StatefulWidget {
  @override
  State<NavBarContent> createState() => _NavBarContentState();
}

class _NavBarContentState extends State<NavBarContent> with TickerProviderStateMixin {
  final Map<AvesNavItem, Animation<double>> _itemAnimations = {};
  final Set<AnimationController> _animationControllers = {};
  final Set<CurvedAnimation> _curvedAnimations = {};

  @override
  void initState() {
    super.initState();
    _registerWidget(widget);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _initItemAnimations(context);
  }

  @override
  void didUpdateWidget(covariant NavBarContent oldWidget) {
    super.didUpdateWidget(oldWidget);
    _unregisterWidget(oldWidget);
    _registerWidget(widget);
  }

  @override
  void dispose() {
    _unregisterWidget(widget);
    _disposeItemAnimations();
    super.dispose();
  }

  void _registerWidget(NavBarContent widget) {
    widget.collection?.filterChangeNotifier.addListener(_onCollectionFilterChanged);
  }

  void _unregisterWidget(NavBarContent widget) {
    widget.collection?.filterChangeNotifier.removeListener(_onCollectionFilterChanged);
  }

  @override
  Widget build(BuildContext context) {
    final items = context.select<Settings, List<AvesNavItem>>((v) => v.bottomNavigationActions);
    final routingInfo = context.watch<PageRoutingInfo>();

    return Row(
      children: items.map((navItem) {
        final animation = _itemAnimations[navItem]!;
        final stateTransition = routingInfo.getItemStateTransition(navItem);
        final previousState = stateTransition?.previousState ?? .none;
        final currentState = stateTransition?.currentState ?? .none;
        return Expanded(
          child: Tooltip(
            message: navItem.getText(context),
            preferBelow: false,
            child: InkResponse(
              onTap: () {
                routingInfo.userTargetItem = navItem;
                navItem.goTo(context);
              },
              onDoubleTap: settings.bottomNavigationDoubleTapScrollToTop && currentState != NavItemState.none
                  ? () {
                      final controller = PrimaryScrollController.maybeOf(context);
                      if (controller?.hasClients == true) controller!.jumpTo(0);
                    }
                  : null,
              child: SizedBox(
                height: kMinInteractiveDimension,
                child: Center(
                  child: AnimatedBuilder(
                    animation: animation,
                    builder: (context, child) {
                      final t = animation.value;
                      final isSelected = currentState != NavItemState.none;
                      final colorScheme = Theme.of(context).colorScheme;
                      final iconTheme = IconThemeData.lerp(_toIconTheme(previousState), _toIconTheme(currentState), t);
                      final effectiveIconTheme = isSelected
                          ? iconTheme.copyWith(color: colorScheme.onSecondaryContainer)
                          : iconTheme;
                      return IconTheme.merge(
                        data: effectiveIconTheme,
                        child: AnimatedContainer(
                          duration: Duration(milliseconds: 180),
                          curve: Curves.easeInOutCubic,
                          padding: EdgeInsets.symmetric(horizontal: isSelected ? 16 : 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? colorScheme.secondaryContainer : Colors.transparent,
                            borderRadius: BorderRadius.circular(28),
                          ),
                          child: AnimatedSize(
                            duration: Duration(milliseconds: 180),
                            curve: Curves.easeInOutCubic,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                navItem.getIcon(context),
                                if (isSelected) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    navItem.getText(context),
                                    maxLines: 1,
                                    overflow: TextOverflow.fade,
                                    softWrap: false,
                                    style: TextStyle(color: effectiveIconTheme.color),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  void _initItemAnimations(BuildContext context) {
    final items = context.read<Settings>().bottomNavigationActions;
    final duration = context.read<DurationsData>().barContentAnimation;
    final durationMillis = duration.inMilliseconds;
    final routingInfo = context.read<PageRoutingInfo>();
    final now = DateTime.now();

    _disposeItemAnimations();
    _itemAnimations.addEntries(
      items.map((navItem) {
        Animation<double> animation;
        if (durationMillis > 0) {
          final state = routingInfo.getItemStateTransition(navItem);
          final double t = ((now.millisecondsSinceEpoch - (state?.time.millisecondsSinceEpoch ?? 0)) / durationMillis).clamp(0, 1);

          final animationController = AnimationController(
            duration: duration,
            vsync: this,
          )..forward(from: t);
          _animationControllers.add(animationController);

          final curvedAnimation = CurvedAnimation(
            parent: animationController,
            curve: Curves.easeInOutCubic,
          );
          _curvedAnimations.add(curvedAnimation);
          animation = curvedAnimation;
        } else {
          animation = kAlwaysCompleteAnimation;
        }
        return MapEntry(navItem, animation);
      }),
    );
  }

  void _disposeItemAnimations() {
    _curvedAnimations.forEach((v) => v.dispose());
    _curvedAnimations.clear();
    _animationControllers.forEach((v) => v.dispose());
    _animationControllers.clear();
  }

  IconThemeData _toIconTheme(NavItemState itemState) {
    final bottomTheme = BottomNavigationBarTheme.of(context);
    final selectedIconTheme = bottomTheme.selectedIconTheme!;
    final unselectedIconTheme = bottomTheme.unselectedIconTheme!;

    switch (itemState) {
      case NavItemState.none:
        return unselectedIconTheme;
      case NavItemState.partial:
        return unselectedIconTheme.copyWith(
          color: selectedIconTheme.color,
        );
      case NavItemState.full:
        return selectedIconTheme;
    }
  }

  void _onCollectionFilterChanged() => setState(() {});
}
