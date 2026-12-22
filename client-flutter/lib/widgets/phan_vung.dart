import 'package:flutter/material.dart';

class RegionTitle extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color tint;
  const RegionTitle(
    this.title, {
    super.key,
    required this.icon,
    this.tint = const Color(0xFF294B73),
  });
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: tint, size: 20),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: Text(
          title,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: tint,
            height: 1.4,
          ),
        ),
      ),
    ],
  );
}

class InfoBand extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool strong;
  const InfoBand({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    this.strong = false,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: strong ? null : const Color(0xFFE0EAF6),
      gradient: strong
          ? const LinearGradient(colors: [Color(0xFF9C3900), Color(0xFFC54C00)])
          : null,
      border: strong ? null : Border.all(color: const Color(0xFFC2D1E4)),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
            color: strong
                ? Colors.white.withValues(alpha: .15)
                : Colors.white.withValues(alpha: .7),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            icon,
            size: 23,
            color: strong ? Colors.white : const Color(0xFF294B73),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: strong ? 21 : 15,
                  fontWeight: FontWeight.w700,
                  color: strong ? Colors.white : const Color(0xFF294B73),
                  height: 1.35,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 6),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: strong
                        ? const Color(0xFFFFE9DB)
                        : const Color(0xFF486384),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
