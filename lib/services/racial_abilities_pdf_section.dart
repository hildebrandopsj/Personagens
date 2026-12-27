import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/rules/racial_abilities_catalog.dart';

/// Builds a PDF section listing the special racial abilities for [raceId].
///
/// Renders headings and trait text in English when [isEn] is `true` and
/// Portuguese otherwise, using [titleStyle] and [bodyStyle] when provided.
pw.Widget buildRacialAbilitiesPdfSection({
  required String raceId,
  required bool isEn,
  String? classId,
  pw.TextStyle? titleStyle,
  pw.TextStyle? bodyStyle,
}) {
  final lines = RacialAbilitiesCatalog.formattedLinesForRace(
    raceId: raceId,
    isEn: isEn,
    classId: classId,
  );

  final effectiveTitleStyle = titleStyle ??
      pw.TextStyle(
        fontSize: 13,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.grey900,
      );

  final effectiveBodyStyle = bodyStyle ??
      const pw.TextStyle(
        fontSize: 9.5,
        color: PdfColors.grey800,
      );

  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        isEn ? 'Specific Abilities' : 'Habilidades Específicas',
        style: effectiveTitleStyle,
      ),
      pw.SizedBox(height: 6),
      if (lines.isEmpty)
        pw.Text(isEn ? 'None.' : 'Nenhuma.', style: effectiveBodyStyle)
      else
        for (final line in lines)
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 3),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('- ', style: effectiveBodyStyle),
                pw.Expanded(child: pw.Text(line, style: effectiveBodyStyle)),
              ],
            ),
          ),
    ],
  );
}