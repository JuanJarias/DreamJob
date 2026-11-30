import 'package:flutter/material.dart';
import '../../../../core/presentation/theme.dart';
import '../../../../core/presentation/widgets/common.dart';
import '../../domain/entities/form_automation.dart';

/// Shows what Playwright wrote in the external form and a screenshot of the
/// page, so the candidate checks it before pressing submit in the portal.
class FormFillReportCard extends StatelessWidget {
  final FormFillReport report;

  const FormFillReportCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return DjCard(
      key: const Key('form_fill_report'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.task_alt, color: DjColors.green),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Llenamos ${report.filledCount} de ${report.results.length} campos',
                  style: const TextStyle(
                    color: DjColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Así quedó el formulario en el portal. Revísalo y presiona Enviar allá; DreamJob nunca envía por ti.',
            style: TextStyle(color: DjColors.muted, fontSize: 13, height: 1.4),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              report.screenshot,
              key: const Key('form_fill_screenshot'),
              fit: BoxFit.fitWidth,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
          const SizedBox(height: 12),
          for (final result in report.results)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    result.filled ? Icons.check_circle : Icons.remove_circle,
                    size: 18,
                    color: result.filled ? DjColors.green : DjColors.amberInk,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result.filled
                          ? result.label
                          : '${result.label}: ${result.reason ?? 'omitido'}',
                      style: const TextStyle(color: DjColors.ink, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
