import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

/// Generates accessible A4 PDF documents for [WorksheetModel] with optional
/// large-print/dyslexia-friendly sizing, picture-prompt boxes, and an optional
/// separate Answer Key page.
class WorksheetPdfService {
  WorksheetPdfService._();

  /// Builds raw A4 PDF bytes for [worksheet].
  /// When [includeAnswerKey] is true and answers exist, the Answer Key is added
  /// starting on a separate page at the end so teachers can print student copies
  /// independently.
  static Future<Uint8List> buildPdfBytes(
    WorksheetModel worksheet, {
    bool includeAnswerKey = true,
  }) async {
    final pdf = pw.Document();
    final large = worksheet.isLargePrintFriendly;

    // Larger fonts and spacing when Large Print / Dyslexia-friendly mode is on
    final double titleSize = large ? 22 : 17;
    final double sectionTitleSize = large ? 16 : 13;
    final double bodySize = large ? 14 : 11;
    final double smallSize = large ? 12 : 9.5;
    final double questionGap = large ? 18 : 12;
    final double lineHeight = large ? 1.5 : 1.3;

    // Standard built-in sans-serif fonts ensure instant offline PDF generation
    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.all(large ? 36 : 28),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (context) => _buildPageHeader(worksheet, smallSize),
        footer: (context) => _buildPageFooter(context, smallSize),
        build: (context) {
          final widgets = <pw.Widget>[
            // Title
            pw.Text(
              worksheet.title,
              style: pw.TextStyle(
                fontSize: titleSize,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.indigo900,
              ),
            ),
            pw.SizedBox(height: 6),

            // Student Name / Date box (blank for printed classroom handouts)
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.grey500, width: 1),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Name: ___________________________',
                    style: pw.TextStyle(fontSize: bodySize),
                  ),
                  pw.Text(
                    'Date: ______________',
                    style: pw.TextStyle(fontSize: bodySize),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 12),

            // General Worksheet Instructions
            if (worksheet.instructions.isNotEmpty) ...[
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.blue50,
                  borderRadius: pw.BorderRadius.circular(4),
                  border: pw.Border.all(color: PdfColors.blue200),
                ),
                child: pw.Text(
                  worksheet.instructions,
                  style: pw.TextStyle(
                    fontSize: bodySize,
                    lineSpacing: large ? 4 : 2,
                  ),
                ),
              ),
              pw.SizedBox(height: 14),
            ],
          ];

          // Sections & Questions
          for (final section in worksheet.sections) {
            widgets.add(
              pw.Container(
                margin: const pw.EdgeInsets.only(top: 6, bottom: 8),
                padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      section.sectionTitle,
                      style: pw.TextStyle(
                        fontSize: sectionTitleSize,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.black,
                      ),
                    ),
                    if (section.instructions.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        section.instructions,
                        style: pw.TextStyle(
                          fontSize: smallSize,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );

            for (final q in section.questions) {
              widgets.add(
                _buildPdfQuestion(
                  q,
                  large: large,
                  includePictureBoxes: worksheet.includePictureBoxes,
                  bodySize: bodySize,
                  smallSize: smallSize,
                  lineHeight: lineHeight,
                ),
              );
              widgets.add(pw.SizedBox(height: questionGap));
            }
          }

          return widgets;
        },
      ),
    );

    // Optional Separate Answer Key Page
    if (includeAnswerKey && worksheet.answerKey.isNotEmpty) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.all(large ? 36 : 28),
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
          header: (context) => pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 8),
            margin: const pw.EdgeInsets.only(bottom: 12),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey400, width: 1),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'TEACHER ANSWER KEY',
                  style: pw.TextStyle(
                    fontSize: 13,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.green900,
                  ),
                ),
                pw.Text(
                  '${worksheet.subject} | ${worksheet.grade}',
                  style: pw.TextStyle(fontSize: smallSize, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          footer: (context) => _buildPageFooter(context, smallSize),
          build: (context) {
            return [
              pw.Text(
                worksheet.title,
                style: pw.TextStyle(
                  fontSize: sectionTitleSize + 2,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),
              ...worksheet.answerKey.map(
                (entry) => pw.Container(
                  margin: const pw.EdgeInsets.only(bottom: 8),
                  padding: const pw.EdgeInsets.all(8),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.grey100,
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Question ${entry.questionNumber}: ${entry.answer}',
                        style: pw.TextStyle(
                          fontSize: bodySize,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (entry.explanation != null &&
                          entry.explanation!.isNotEmpty) ...[
                        pw.SizedBox(height: 3),
                        pw.Text(
                          entry.explanation!,
                          style: pw.TextStyle(
                            fontSize: smallSize,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (worksheet.teacherNotes.isNotEmpty) ...[
                pw.SizedBox(height: 14),
                pw.Container(
                  width: double.infinity,
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.amber50,
                    border: pw.Border.all(color: PdfColors.amber300),
                    borderRadius: pw.BorderRadius.circular(4),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Classroom Support Notes',
                        style: pw.TextStyle(
                          fontSize: bodySize,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.amber900,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        worksheet.teacherNotes,
                        style: pw.TextStyle(fontSize: smallSize),
                      ),
                    ],
                  ),
                ),
              ],
            ];
          },
        ),
      );
    }

    return pdf.save();
  }

  /// Opens the native print / save PDF dialog via `printing`.
  static Future<void> printWorksheet(
    WorksheetModel worksheet, {
    bool includeAnswerKey = true,
  }) async {
    final bytes = await buildPdfBytes(
      worksheet,
      includeAnswerKey: includeAnswerKey,
    );
    await Printing.layoutPdf(
      name: '${_safeFileName(worksheet.title)}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  /// Shares the generated PDF file via the platform share sheet / browser download.
  static Future<void> shareWorksheet(
    WorksheetModel worksheet, {
    bool includeAnswerKey = true,
  }) async {
    final bytes = await buildPdfBytes(
      worksheet,
      includeAnswerKey: includeAnswerKey,
    );
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${_safeFileName(worksheet.title)}.pdf',
    );
  }

  static pw.Widget _buildPageHeader(WorksheetModel worksheet, double smallSize) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 6),
      margin: const pw.EdgeInsets.only(bottom: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.8),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${worksheet.subject} | ${worksheet.grade}',
            style: pw.TextStyle(
              fontSize: smallSize,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
          pw.Text(
            worksheet.isLargePrintFriendly ? 'Large Print Edition' : 'Classroom Worksheet',
            style: pw.TextStyle(fontSize: smallSize, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPageFooter(pw.Context context, double smallSize) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'AI-generated educational material. Teacher reviewed.',
            style: pw.TextStyle(fontSize: smallSize - 1, color: PdfColors.grey600),
          ),
          pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: pw.TextStyle(fontSize: smallSize - 1, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildPdfQuestion(
    WorksheetQuestionModel q, {
    required bool large,
    required bool includePictureBoxes,
    required double bodySize,
    required double smallSize,
    required double lineHeight,
  }) {
    final children = <pw.Widget>[
      pw.Text(
        '${q.questionNumber}. ${q.prompt}',
        style: pw.TextStyle(
          fontSize: bodySize,
          fontWeight: pw.FontWeight.bold,
          lineSpacing: large ? 4 : 2,
        ),
      ),
    ];

    if (q.hint != null && q.hint!.isNotEmpty) {
      children.add(pw.SizedBox(height: 3));
      children.add(
        pw.Text(
          'Hint: ${q.hint}',
          style: pw.TextStyle(
            fontSize: smallSize,
            fontStyle: pw.FontStyle.italic,
            color: PdfColors.grey700,
          ),
        ),
      );
    }

    // Optional Picture-Prompt Box (or always shown for drawing prompts)
    if (includePictureBoxes ||
        q.type == WorksheetQuestionTypes.drawingPrompt) {
      children.add(pw.SizedBox(height: 8));
      children.add(
        pw.Container(
          width: double.infinity,
          height: q.type == WorksheetQuestionTypes.drawingPrompt ? 110 : 68,
          padding: const pw.EdgeInsets.all(6),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey500, width: 1),
            borderRadius: pw.BorderRadius.circular(4),
          ),
          child: pw.Align(
            alignment: pw.Alignment.topLeft,
            child: pw.Text(
              q.type == WorksheetQuestionTypes.drawingPrompt
                  ? 'Draw your picture here:'
                  : 'Picture Space',
              style: pw.TextStyle(fontSize: smallSize - 1, color: PdfColors.grey500),
            ),
          ),
        ),
      );
    }

    // Render options for Circle/Tick or True/False
    if (q.type == WorksheetQuestionTypes.trueFalse) {
      final opts = q.options.isNotEmpty ? q.options : const ['True', 'False'];
      children.add(pw.SizedBox(height: 8));
      children.add(_buildCheckboxOptions(opts, bodySize));
    } else if (q.options.isNotEmpty) {
      children.add(pw.SizedBox(height: 8));
      children.add(_buildCheckboxOptions(q.options, bodySize));
    }

    // Render matching columns
    if (q.matchingPairs.isNotEmpty) {
      children.add(pw.SizedBox(height: 8));
      children.add(_buildMatchingTable(q.matchingPairs, bodySize));
    }

    // Render writing lines for Short Answer, Fill in Blanks, or Trace & Write
    final needsWritingLines = q.type == WorksheetQuestionTypes.shortAnswer ||
        q.type == WorksheetQuestionTypes.traceAndWrite ||
        (q.type == WorksheetQuestionTypes.fillInTheBlanks &&
            !q.prompt.contains('___'));

    if (needsWritingLines) {
      final lineCount = q.answerSpaceLines.clamp(1, 5);
      final double lineGap = large ? 28 : 22;
      for (var i = 0; i < lineCount; i++) {
        children.add(pw.SizedBox(height: lineGap));
        children.add(
          pw.Container(
            width: double.infinity,
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.grey600, width: 0.8),
              ),
            ),
          ),
        );
      }
    }

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: children,
    );
  }

  static pw.Widget _buildCheckboxOptions(List<String> options, double bodySize) {
    return pw.Wrap(
      spacing: 18,
      runSpacing: 8,
      children: options.map((opt) {
        return pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Container(
              width: 14,
              height: 14,
              decoration: pw.BoxDecoration(
                border: pw.Border.all(color: PdfColors.black, width: 1),
              ),
            ),
            pw.SizedBox(width: 6),
            pw.Text(opt, style: pw.TextStyle(fontSize: bodySize)),
          ],
        );
      }).toList(),
    );
  }

  static pw.Widget _buildMatchingTable(
    List<MatchingPairModel> pairs,
    double bodySize,
  ) {
    // Shuffle the right column deterministically so students match them!
    final rightItems = pairs.map((p) => p.right).toList();
    if (rightItems.length > 1) {
      final rotated = [...rightItems.sublist(1), rightItems.first];
      rightItems
        ..clear()
        ..addAll(rotated);
    }

    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: const {
        0: pw.FlexColumnWidth(1),
        1: pw.FixedColumnWidth(40),
        2: pw.FlexColumnWidth(1),
      },
      children: List.generate(pairs.length, (i) {
        final letter = String.fromCharCode(65 + i);
        return pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                '${i + 1}. ${pairs[i].left}',
                style: pw.TextStyle(fontSize: bodySize),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Center(
                child: pw.Text('___', style: pw.TextStyle(fontSize: bodySize)),
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(6),
              child: pw.Text(
                '$letter. ${rightItems[i]}',
                style: pw.TextStyle(fontSize: bodySize),
              ),
            ),
          ],
        );
      }),
    );
  }

  static String _safeFileName(String title) {
    final cleaned = title
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'worksheet' : cleaned;
  }
}
