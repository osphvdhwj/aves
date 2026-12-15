import 'package:aves/widgets/common/fx/blurred.dart';
import 'package:material_ui/material_ui.dart';

class GlassMenuIcon extends StatelessWidget {
  final bool enabled;
  final Widget icon;

  const new({
    super.key,
    required this.enabled,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return BlurredOval(
      enabled: enabled,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: theme.colorScheme.surface.withValues(alpha: enabled ? .72 : 1),
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: .35),
          ),
          boxShadow: [
            BoxShadow(
              color: theme.shadowColor.withValues(alpha: .22),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: SizedBox.square(
          dimension: 40,
          child: Center(child: icon),
        ),
      ),
    );
  }
}
