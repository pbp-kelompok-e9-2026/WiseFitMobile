import 'package:flutter/material.dart';

import '../models/worth_to_buy.dart';
import '../theme/wisefit_theme.dart';

class EditorialHeading extends StatelessWidget {
  const EditorialHeading({
    super.key,
    required this.first,
    required this.second,
  });
  final String first;
  final String second;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      children: [
        TextSpan(text: '$first\n'),
        TextSpan(
          text: second,
          style: const TextStyle(
            color: WiseFitStyle.olive,
            fontStyle: FontStyle.italic,
          ),
        ),
      ],
    ),
    style: Theme.of(context).textTheme.headlineMedium,
  );
}

class GarmentMark extends StatelessWidget {
  const GarmentMark({super.key, required this.name, this.alternate = false});
  final String name;
  final bool alternate;

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 62,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: alternate ? WiseFitStyle.blush : WiseFitStyle.sage,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(25),
        bottom: Radius.circular(3),
      ),
    ),
    child: Text(
      name.characters.first.toUpperCase(),
      style: WiseFitStyle.display(32),
    ),
  );
}

class AnalysisVerdict extends StatelessWidget {
  const AnalysisVerdict({super.key, required this.result});
  final AnalysisResult result;

  @override
  Widget build(BuildContext context) {
    final copy = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'YANG BISA KAMU PERTIMBANGKAN',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          result.recommendation,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(result.reason),
      ],
    );
    final score = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${result.score}'),
              const TextSpan(
                text: '/100',
                style: TextStyle(fontFamily: 'HankenGrotesk', fontSize: 14),
              ),
            ],
          ),
          style: WiseFitStyle.display(76),
        ),
        const Text('Purchase score', style: TextStyle(fontSize: 12)),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: WiseFitStyle.sage,
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 480
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(child: copy),
                  const SizedBox(width: 24),
                  score,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  copy,
                  const SizedBox(height: 20),
                  const Divider(color: WiseFitStyle.olive),
                  const SizedBox(height: 8),
                  score,
                ],
              ),
      ),
    );
  }
}
