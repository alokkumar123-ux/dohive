import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';

class DohiveBottomNavBar extends StatelessWidget {
  const DohiveBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTabSelected,
    required this.onPostTap,
  });

  final int currentIndex;
  final ValueChanged<int> onTabSelected;
  final VoidCallback onPostTap;

  static const _tabs = [
    (
      index: 0,
      label: 'Home',
      icon: CupertinoIcons.house,
      selectedIcon: CupertinoIcons.house_fill,
    ),
    (
      index: 1,
      label: 'Explore',
      icon: CupertinoIcons.search,
      selectedIcon: CupertinoIcons.search,
    ),
    (
      index: 3,
      label: 'Activity',
      icon: CupertinoIcons.chart_pie,
      selectedIcon: CupertinoIcons.chart_pie_fill,
    ),
    (
      index: 4,
      label: 'Profile',
      icon: CupertinoIcons.person_crop_circle,
      selectedIcon: CupertinoIcons.person_crop_circle_fill,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeIndex = _tabs.indexWhere((tab) => tab.index == currentIndex);
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
        child: SizedBox(
          height: 56,
          child: Row(
            spacing: 6,
            children: [
              Expanded(
                child: Material(
                  color: Colors.black,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: Padding(
                    padding: const EdgeInsets.all(3),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedAlign(
                          alignment: Alignment(
                            -1 + 2 * activeIndex.clamp(0, 3) / 3,
                            0,
                          ),
                          duration: motionDuration(context, 280),
                          curve: Curves.easeOutCubic,
                          child: const FractionallySizedBox(
                            widthFactor: .25,
                            child: Center(
                              child: SizedBox.square(
                                dimension: 50,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.fromBorderSide(
                                      BorderSide(
                                        color: Colors.white,
                                        width: 1.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final tab in _tabs)
                              Expanded(
                                child: _NavButton(
                                  label: tab.label,
                                  selected: currentIndex == tab.index,
                                  icon: currentIndex == tab.index
                                      ? tab.selectedIcon
                                      : tab.icon,
                                  iconColor: Colors.white,
                                  onTap: () => onTabSelected(tab.index),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox.square(
                dimension: 56,
                child: Material(
                  color: const Color(0xFFFFC375),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: _NavButton(
                    label: 'Post',
                    icon: CupertinoIcons.tray_arrow_up,
                    iconColor: Colors.black,
                    onTap: onPostTap,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.icon,
    required this.iconColor,
    required this.onTap,
    this.selected,
  });

  final String label;
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Center(child: Icon(icon, color: iconColor, size: 24)),
        ),
      ),
    );
  }
}
