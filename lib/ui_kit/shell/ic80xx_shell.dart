import 'package:flutter/material.dart';
import '../theme/brand_theme_extension.dart';
import '../tokens/app_tokens.dart';

class ShellDestinationItem {
  const ShellDestinationItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String id;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

class Ic80xxShell extends StatelessWidget {
  const Ic80xxShell({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelect,
    required this.child,
  });

  final List<ShellDestinationItem> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelect;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final wide = MediaQuery.sizeOf(context).width >= 760;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: brand.surface,
              selectedIndex: currentIndex,
              onDestinationSelected: onSelect,
              labelType: NavigationRailLabelType.all,
              destinations: destinations
                  .map(
                    (d) => NavigationRailDestination(
                      icon: Icon(d.icon),
                      selectedIcon: Icon(d.selectedIcon, color: brand.primary),
                      label: Text(d.label),
                    ),
                  )
                  .toList(),
            ),
            const VerticalDivider(width: 1),
            Expanded(child: child),
          ],
        ),
      );
    }

    return Scaffold(
      body: child,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: brand.surface,
              borderRadius: AppRadius.brLg,
              border: Border.all(
                color: brand.border.withValues(alpha: brand.isDark ? 0.9 : 0.75),
              ),
              boxShadow: brand.isDark
                  ? null
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
            ),
            child: SizedBox(
              height: 62,
              child: Row(
                children: List.generate(destinations.length, (i) {
                  final d = destinations[i];
                  final selected = i == currentIndex;
                  final color = selected ? brand.primary : brand.textMuted;
                  return Expanded(
                    child: InkWell(
                      borderRadius: AppRadius.brLg,
                      onTap: () => onSelect(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 6,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedContainer(
                              duration: AppMotion.durationOf(
                                context,
                                const Duration(milliseconds: 160),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: selected
                                    ? brand.primary.withValues(
                                        alpha: brand.isDark ? 0.22 : 0.12,
                                      )
                                    : Colors.transparent,
                                borderRadius: AppRadius.brPill,
                              ),
                              child: Icon(
                                selected ? d.selectedIcon : d.icon,
                                size: 22,
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                d.label,
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: color,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
