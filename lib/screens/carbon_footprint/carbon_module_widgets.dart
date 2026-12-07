import 'package:material_ui/material_ui.dart';

import 'package:flutter/services.dart';

import 'carbon_theme.dart';

// ------------------------------------------------------------------ tata letak

/// Daftar yang bisa di-scroll, dengan lebar konten dibatasi di layar lebar (tablet).
class CarbonScroll extends StatelessWidget {
  const CarbonScroll({
    super.key,
    required this.children,
    this.controller,
    this.onRefresh,
    this.bottomPadding = 56,
  });

  final List<Widget> children;
  final ScrollController? controller;
  final Future<void> Function()? onRefresh;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final list = LayoutBuilder(
      builder: (context, constraints) {
        const maxContent = 860.0;
        var side = 20.0;
        if (constraints.maxWidth >= 700) {
          side = (constraints.maxWidth - maxContent) / 2;
          if (side < 32) side = 32;
        }
        return ListView(
          controller: controller,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(side, 24, side, bottomPadding),
          children: children,
        );
      },
    );
    final refresh = onRefresh;
    if (refresh == null) return list;
    return RefreshIndicator(
      color: CarbonColors.ink,
      backgroundColor: CarbonColors.ivory,
      onRefresh: refresh,
      child: list,
    );
  }
}

/// Kepala halaman: eyebrow, judul serif (dengan baris miring opsional), dan deskripsi.
class PageHead extends StatelessWidget {
  const PageHead({
    super.key,
    required this.eyebrow,
    required this.title,
    this.italicTitle,
    this.lede,
    this.action,
  });

  final String eyebrow;
  final String title;
  final String? italicTitle;
  final String? lede;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 700;
    final size = wide ? 56.0 : 40.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(eyebrow.toUpperCase(), style: CarbonText.eyebrow()),
        const SizedBox(height: 14),
        Text(title, style: CarbonText.display(size)),
        if (italicTitle != null)
          Text(
            italicTitle!,
            style: CarbonText.display(
              size,
              color: CarbonColors.olive,
              style: FontStyle.italic,
            ),
          ),
        if (lede != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                lede!,
                style: CarbonText.body(
                  16,
                  color: CarbonColors.inkSoft,
                  height: 1.55,
                ),
              ),
            ),
          ),
        if (action != null)
          Padding(padding: const EdgeInsets.only(top: 20), child: action!),
      ],
    );
  }
}

/// Judul bagian bernomor, misalnya "01  Faktor emisi per bahan ———".
class SectionHeading extends StatelessWidget {
  const SectionHeading({super.key, required this.title, this.number});

  final String title;
  final String? number;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          if (number != null) ...[
            Text(
              number!,
              style: CarbonText.body(13, color: CarbonColors.inkSoft),
            ),
            const SizedBox(width: 12),
          ],
          Flexible(
            child: Text(
              title,
              style: CarbonText.body(19, weight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: 16),
          const Expanded(child: Divider(color: CarbonColors.line, height: 1)),
        ],
      );
}

/// Grid isian: satu kolom di HP, [maxColumns] kolom di layar lebar.
class FieldGrid extends StatelessWidget {
  const FieldGrid({
    super.key,
    required this.children,
    this.maxColumns = 2,
    this.spacing = 32,
    this.runSpacing = 24,
  });

  final List<Widget> children;
  final int maxColumns;
  final double spacing;
  final double runSpacing;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          final columns = constraints.maxWidth >= 640 ? maxColumns : 1;
          final width = (constraints.maxWidth - spacing * (columns - 1)) / columns;
          return Wrap(
            spacing: spacing,
            runSpacing: runSpacing,
            children: [
              for (final child in children) SizedBox(width: width, child: child),
            ],
          );
        },
      );
}

// -------------------------------------------------------------------- statistik

/// Satu statistik: garis tipis di atas, angka serif besar, label, lalu [footer]
/// (batang atau titik).
class StatBlock extends StatelessWidget {
  const StatBlock({
    super.key,
    required this.value,
    required this.label,
    this.prefix,
    this.footer,
  });

  final String value;
  final String? prefix;
  final String label;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.only(top: 8),
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: CarbonColors.ink)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      if (prefix != null)
                        Padding(
                          padding: const EdgeInsets.only(right: 3),
                          child: Text(prefix!, style: CarbonText.display(20)),
                        ),
                      Text(value, style: CarbonText.display(50)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label.toUpperCase(),
              style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
            ),
            if (footer != null)
              Padding(padding: const EdgeInsets.only(top: 18), child: footer),
          ],
        ),
      );
}

/// Batang progres tipis. Terisi dengan animasi saat pertama tampil.
class StatBar extends StatelessWidget {
  const StatBar({super.key, required this.percent, required this.color});

  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final bounded = percent < 0 ? 0 : (percent > 100 ? 100 : percent);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: bounded / 100.0),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => Container(
        height: 5,
        color: CarbonColors.track,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value,
          child: Container(color: color),
        ),
      ),
    );
  }
}

class WearDots extends StatelessWidget {
  const WearDots({super.key, required this.dots});

  final List<bool> dots;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 3,
        runSpacing: 3,
        children: [
          for (final on in dots)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? CarbonColors.ink : CarbonColors.dotOff,
              ),
            ),
        ],
      );
}

/// Label kecil berbentuk pil.
class CarbonTag extends StatelessWidget {
  const CarbonTag({
    super.key,
    required this.label,
    this.background = CarbonColors.sage,
  });

  final String label;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label, style: CarbonText.body(12, weight: FontWeight.w500)),
      );
}

// ----------------------------------------------------------------- tombol, tautan

class LinkAction extends StatelessWidget {
  const LinkAction({
    super.key,
    required this.label,
    required this.onTap,
    this.color = CarbonColors.ink,
    this.arrow = false,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final bool arrow;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Container(
            padding: const EdgeInsets.only(bottom: 2),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: color)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: CarbonText.body(14, weight: FontWeight.w500, color: color),
                ),
                if (arrow)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text('→', style: CarbonText.body(16, color: color)),
                  ),
              ],
            ),
          ),
        ),
      );
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.outline = false,
    this.danger = false,
    this.expand = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool outline;
  final bool danger;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final fill = danger ? CarbonColors.clay : CarbonColors.ink;
    final textColor = outline ? CarbonColors.ink : CarbonColors.ivory;
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2, color: textColor),
          )
        : Text(
            label,
            style: CarbonText.body(14, weight: FontWeight.w500, color: textColor),
          );
    final VoidCallback? tap = loading ? () {} : onPressed;
    const padding = EdgeInsets.symmetric(horizontal: 28);
    const minimum = Size(0, 48);
    final Widget button = outline
        ? OutlinedButton(
            onPressed: tap,
            style: OutlinedButton.styleFrom(
              foregroundColor: CarbonColors.ink,
              side: BorderSide(color: danger ? CarbonColors.clay : CarbonColors.ink),
              shape: const StadiumBorder(),
              minimumSize: minimum,
              padding: padding,
            ),
            child: child,
          )
        : FilledButton(
            onPressed: tap,
            style: FilledButton.styleFrom(
              backgroundColor: fill,
              foregroundColor: CarbonColors.ivory,
              shape: const StadiumBorder(),
              minimumSize: minimum,
              padding: padding,
            ),
            child: child,
          );
    return expand ? SizedBox(width: double.infinity, child: button) : button;
  }
}

// ------------------------------------------------------------------------ isian

/// Kolom isian bergaya garis bawah, dengan label kecil huruf kapital di atasnya.
class CarbonField extends StatelessWidget {
  const CarbonField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.helper,
    this.errorText,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.obscure = false,
    this.textInputAction,
    this.autofillHints,
    this.maxLength,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final String? helper;
  final String? errorText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final bool obscure;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final Widget? suffix;

  @override
  Widget build(BuildContext context) {
    final lineColor = errorText != null ? CarbonColors.clay : CarbonColors.ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
        ),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          obscureText: obscure,
          textInputAction: textInputAction,
          autofillHints: autofillHints,
          maxLength: maxLength,
          cursorColor: CarbonColors.ink,
          style: CarbonText.body(17),
          decoration: InputDecoration(
            isDense: true,
            counterText: '',
            hintText: hint,
            hintStyle: CarbonText.body(
              17,
              color: CarbonColors.inkSoft.withValues(alpha: 0.6),
            ),
            suffixIcon: suffix,
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(color: lineColor),
            ),
            focusedBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: errorText != null
                    ? CarbonColors.clay
                    : CarbonColors.sageDeep,
                width: 2,
              ),
            ),
          ),
        ),
        _FieldNote(errorText: errorText, helper: helper),
      ],
    );
  }
}

class _FieldNote extends StatelessWidget {
  const _FieldNote({this.errorText, this.helper});

  final String? errorText;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    if (errorText != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          errorText!,
          style: CarbonText.body(13, color: CarbonColors.clay, height: 1.4),
        ),
      );
    }
    if (helper != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(
          helper!,
          style: CarbonText.body(13, color: CarbonColors.inkSoft, height: 1.4),
        ),
      );
    }
    return const SizedBox.shrink();
  }
}

class PickerOption<T> {
  const PickerOption(this.value, this.label);

  final T value;
  final String label;
}

class _Picked<T> {
  const _Picked(this.value);
  final T value;
}

/// Pengganti dropdown: menampilkan pilihan di bottom sheet. Lebih nyaman di HP dan
/// tidak bergantung pada API dropdown bawaan yang berubah antarversi Flutter.
class PickerField<T> extends StatelessWidget {
  const PickerField({
    super.key,
    required this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.hint = 'Select',
    this.errorText,
    this.helper,
  });

  final String label;
  final List<PickerOption<T>> options;
  final T? value;
  final ValueChanged<T> onChanged;
  final String hint;
  final String? errorText;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    String? current;
    for (final option in options) {
      if (option.value == value) current = option.label;
    }
    final lineColor = errorText != null ? CarbonColors.clay : CarbonColors.ink;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label.toUpperCase(),
          style: CarbonText.eyebrow(color: CarbonColors.inkSoft),
        ),
        InkWell(
          onTap: options.isEmpty ? null : () => _open(context),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: lineColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    current ?? hint,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CarbonText.body(
                      17,
                      color: current == null
                          ? CarbonColors.inkSoft.withValues(alpha: 0.6)
                          : CarbonColors.ink,
                    ),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, size: 22),
              ],
            ),
          ),
        ),
        _FieldNote(errorText: errorText, helper: helper),
      ],
    );
  }

  Future<void> _open(BuildContext context) async {
    final picked = await showModalBottomSheet<_Picked<T>>(
      context: context,
      backgroundColor: CarbonColors.ivory,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final option in options)
                ListTile(
                  title: Text(
                    option.label,
                    style: CarbonText.body(
                      16,
                      weight: option.value == value
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                  trailing: option.value == value
                      ? const Icon(Icons.check, color: CarbonColors.sageDeep)
                      : null,
                  onTap: () =>
                      Navigator.pop(sheetContext, _Picked<T>(option.value)),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked != null) onChanged(picked.value);
  }
}

// ------------------------------------------------------------- umpan balik

void showCarbonSnack(BuildContext context, String message, {bool error = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      content: Text(message, style: CarbonText.body(14, color: CarbonColors.ivory)),
      backgroundColor: error ? CarbonColors.clay : CarbonColors.ink,
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 3),
    ),
  );
}

Future<bool> confirmCarbon(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool danger = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: CarbonColors.ivory,
      surfaceTintColor: Colors.transparent,
      title: Text(title, style: CarbonText.display(28, height: 1.1)),
      content: Text(
        message,
        style: CarbonText.body(15, color: CarbonColors.inkSoft),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(
            cancelLabel,
            style: CarbonText.body(14, weight: FontWeight.w500),
          ),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          style: FilledButton.styleFrom(
            backgroundColor: danger ? CarbonColors.clay : CarbonColors.ink,
            foregroundColor: CarbonColors.ivory,
            shape: const StadiumBorder(),
          ),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

class CarbonLoading extends StatelessWidget {
  const CarbonLoading({super.key});

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: CarbonColors.sageDeep,
          ),
        ),
      );
}

class CarbonErrorView extends StatelessWidget {
  const CarbonErrorView({
    super.key,
    required this.error,
    required this.onRetry,
    this.retryLabel = 'Try again',
  });

  final Object error;
  final VoidCallback onRetry;
  final String retryLabel;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 36,
              color: CarbonColors.inkSoft,
            ),
            const SizedBox(height: 12),
            Text(
              error.toString(),
              textAlign: TextAlign.center,
              style: CarbonText.body(15, color: CarbonColors.inkSoft),
            ),
            const SizedBox(height: 20),
            PillButton(label: retryLabel, outline: true, onPressed: onRetry),
          ],
        ),
      );
}
