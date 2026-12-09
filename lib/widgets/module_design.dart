import 'package:material_ui/material_ui.dart';

import '../models/worth_to_buy.dart';
import '../theme/wisefit_theme.dart';

class EditorialLabel extends StatelessWidget {
  const EditorialLabel(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text.toUpperCase(),
    style: const TextStyle(
      fontSize: 9,
      letterSpacing: 1.6,
      color: WiseFitStyle.soft,
      height: 1.5,
    ),
  );
}

class ModuleIntro extends StatelessWidget {
  const ModuleIntro({
    super.key,
    this.label = '02 — Analyze',
    this.title = "The price isn't the whole story.",
    this.description =
        'WiseFit turns a potential purchase into a clearer decision.',
  });
  final String label;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      EditorialLabel(label),
      const SizedBox(height: 18),
      Text(title, style: WiseFitStyle.display(40)),
      const SizedBox(height: 16),
      Text(description, style: const TextStyle(color: WiseFitStyle.soft)),
    ],
  );
}

class ScoreRing extends StatelessWidget {
  const ScoreRing({super.key, required this.score, this.size = 64});
  final int score;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Purchase score $score dari 100',
    excludeSemantics: true,
    child: Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: WiseFitStyle.olive, width: 1.5),
      ),
      child: Text('$score', style: WiseFitStyle.display(size * .47)),
    ),
  );
}

class AnalysisSummary extends StatelessWidget {
  const AnalysisSummary({super.key, required this.item, this.onTap});
  final PurchaseAnalysis item;
  final VoidCallback? onTap;

  Widget metric(String label, String value, {bool unavailable = false}) =>
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EditorialLabel(label),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: unavailable
                      ? const TextStyle(fontSize: 14, color: WiseFitStyle.soft)
                      : WiseFitStyle.display(28),
                ),
              ),
            ],
          ),
        ),
      );

  Widget row(Widget first, Widget second) => IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [first, const VerticalDivider(width: 1, thickness: 1), second],
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: onTap != null,
    child: Material(
      color: WiseFitStyle.paper,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(3),
        side: const BorderSide(color: WiseFitStyle.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EditorialLabel('Item'),
                        const SizedBox(height: 6),
                        Text(item.name, style: WiseFitStyle.display(27)),
                        const SizedBox(height: 6),
                        Text(
                          'PRICE  ·  ${rupiah(item.inputs['price'])}',
                          style: const TextStyle(
                            fontSize: 10,
                            letterSpacing: .9,
                            color: WiseFitStyle.soft,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  ScoreRing(score: item.result.score),
                ],
              ),
            ),
            const Divider(height: 1),
            row(
              metric('Estimated wears', '${item.inputs['expected_wears']}×'),
              metric('Cost per wear', rupiah(item.result.costPerWear)),
            ),
            const Divider(height: 1),
            row(
              metric(
                'Carbon footprint',
                item.carbon == null
                    ? 'Belum tersedia'
                    : '${item.carbon} kg CO₂e',
                unavailable: item.carbon == null,
              ),
              metric('Purchase score', '${item.result.score}/100'),
            ),
          ],
        ),
      ),
    ),
  );
}

class AnalysisVerdict extends StatelessWidget {
  const AnalysisVerdict({super.key, required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const EditorialLabel('Rekomendasi'),
      const SizedBox(height: 10),
      Text(result.recommendation, style: WiseFitStyle.display(29)),
      const SizedBox(height: 10),
      Text(result.reason, style: const TextStyle(color: WiseFitStyle.soft)),
    ],
  );
}
