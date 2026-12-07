import 'package:material_ui/material_ui.dart';

import 'package:wisefit_mobile/models/lifecycle.dart';
import 'package:wisefit_mobile/screens/lifecycle/lifecycle_theme.dart';

/// Badge rekomendasi, misalnya "● REPAIR".
class RecommendationBadge extends StatelessWidget {
  const RecommendationBadge({required this.recommendation, super.key});

  final String recommendation;

  @override
  Widget build(BuildContext context) {
    final colors = recommendationColors(recommendation);
    final label = LifecycleChoices.labelOf(
      LifecycleChoices.recommendations,
      recommendation,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: LifecycleText.sans(
              10,
              color: colors.foreground,
              weight: FontWeight.w500,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tombol pil, dipakai untuk filter rekomendasi dan status.
class LifecyclePill extends StatelessWidget {
  const LifecyclePill({
    required this.label,
    this.selected = false,
    this.onTap,
    this.trailing,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? LifecycleColors.ink : Colors.transparent,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? LifecycleColors.ink : LifecycleColors.line,
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: LifecycleText.sans(
                  12,
                  color: selected ? LifecycleColors.ivory : LifecycleColors.ink,
                  weight: FontWeight.w500,
                ),
              ),
              if (trailing != null) ...[const SizedBox(width: 6), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

/// Alur Wear → Repair → Reuse → Recycle di bagian atas halaman.
class LifecycleFlow extends StatelessWidget {
  const LifecycleFlow({super.key});

  static const _steps = [
    ('Wear', LifecycleColors.wear),
    ('Repair', LifecycleColors.repair),
    ('Reuse', LifecycleColors.reuse),
    ('Recycle', LifecycleColors.recycle),
  ];

  @override
  Widget build(BuildContext context) {
    final children = <Widget>[];
    for (var i = 0; i < _steps.length; i++) {
      if (i > 0) {
        children.add(
          Text(
            '→',
            style: LifecycleText.sans(14, color: LifecycleColors.inkSoft),
          ),
        );
      }
      children.add(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _steps[i].$2,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(height: 6),
            Text(_steps[i].$1, style: LifecycleText.serif(18)),
          ],
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: children,
    );
  }
}

/// Field formulir bergaya garis bawah dengan label kapital di atasnya.
class LifecycleField extends StatelessWidget {
  const LifecycleField({required this.label, required this.child, super.key});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: LifecycleText.caps(10)),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}

/// Dekorasi input garis bawah sesuai desain formulir.
InputDecoration lifecycleInputDecoration({String? hint, String? errorText}) {
  const underline = UnderlineInputBorder(
    borderSide: BorderSide(color: LifecycleColors.ink),
  );
  return InputDecoration(
    hintText: hint,
    hintStyle: LifecycleText.sans(15, color: LifecycleColors.inkSoft),
    errorText: errorText,
    isDense: true,
    filled: false,
    contentPadding: const EdgeInsets.only(bottom: 8),
    border: underline,
    enabledBorder: underline,
    focusedBorder: const UnderlineInputBorder(
      borderSide: BorderSide(color: LifecycleColors.ink, width: 2),
    ),
  );
}
