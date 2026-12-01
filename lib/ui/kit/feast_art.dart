import 'package:flutter/material.dart';

/// A porcelain side plate showing what was actually served, instead of only
/// incrementing a badge. The label remains a separate accessible widget.
class GuestPlate extends StatelessWidget {
  const GuestPlate({super.key, required this.child, this.highlight = false});
  final Widget child;
  final bool highlight;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        colors: [Color(0xFFFFF8E5), Color(0xFFE1CBA4), Color(0xFFFFF3D4)],
        stops: [0, .82, 1],
      ),
      border: Border.all(color: highlight ? const Color(0xFFFFD87F) : const Color(0xFFA18152), width: 1.5),
      boxShadow: const [BoxShadow(color: Color(0x60432D20), blurRadius: 5, offset: Offset(0, 3))],
    ),
    child: Padding(padding: const EdgeInsets.all(4), child: child),
  );
}
