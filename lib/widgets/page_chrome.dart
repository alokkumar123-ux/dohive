import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/theme.dart';
import 'motion.dart';

class DohivePageSurface extends StatelessWidget {
  const DohivePageSurface({super.key, required this.child, this.bottomSafe = false});

  final Widget child;
  final bool bottomSafe;

  static const decoration = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFEFF9F5), Colors.white],
      stops: [0, .6],
    ),
  );

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: decoration,
    child: SafeArea(
      bottom: bottomSafe,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: child,
        ),
      ),
    ),
  );
}

class DohivePageHeading extends StatelessWidget {
  const DohivePageHeading({super.key, required this.title, required this.subtitle, this.trailing});

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(header: true, child: Text(title, style: const TextStyle(
            fontFamily: 'DohiveWordmark', fontSize: 28,
            fontWeight: FontWeight.w900, color: Color(0xFF075B53),
            letterSpacing: -.6, height: 1.2,
          ))),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(color: Color(0xFF5D6867), fontSize: 13, height: 1.35)),
        ],
      )),
      if (trailing != null) ...[const SizedBox(width: 12), trailing!],
    ],
  );
}

class DohiveSurfaceCard extends StatelessWidget {
  const DohiveSurfaceCard({super.key, required this.child, this.padding = const EdgeInsets.all(14)});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xFFE6EBE9)),
      boxShadow: const [BoxShadow(color: Color(0x0900241E), blurRadius: 12, offset: Offset(0, 4))],
    ),
    child: child,
  );
}

class DohiveFilterPill extends StatelessWidget {
  const DohiveFilterPill({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true, selected: selected,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () { HapticFeedback.selectionClick(); onTap(); },
        child: AnimatedContainer(
          duration: motionDuration(context, 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? DohiveTheme.primaryTeal : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: selected ? DohiveTheme.primaryTeal : const Color(0xFFE6EBE9)),
          ),
          child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700,
            color: selected ? Colors.white : const Color(0xFF334E49))),
        ),
      ),
    ),
  );
}

class DohiveEmptyState extends StatelessWidget {
  const DohiveEmptyState({super.key, required this.icon, required this.title, required this.message, this.action});

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: DohiveSurfaceCard(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          CircleAvatar(radius: 30, backgroundColor: DohiveTheme.mintSoft,
            child: Icon(icon, color: DohiveTheme.primaryTeal, size: 29)),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(
            fontWeight: FontWeight.w800, fontSize: 17, color: Color(0xFF172322))),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(
            color: Color(0xFF5D6867), fontSize: 13, height: 1.4)),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ]),
      ),
    ),
  );
}
