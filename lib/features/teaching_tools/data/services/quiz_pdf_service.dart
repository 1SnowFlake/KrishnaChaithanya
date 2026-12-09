import 'dart:typed_data';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';

/// Generates printable A4 PDF documents for [QuizModel], with an optional
/// separate Teacher Answer Key page.
class QuizPdfService {
  QuizPdfService._();

  static Future<Uint8List> buildPdfBytes(
    QuizModel quiz, {
    bool includeAnswerKey = true,
  }) async {
    final pdf = pw.Document();
    final font = pw.Font.helvetica();
    final fontBold = pw.Font.helveticaBold();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        theme: pw.ThemeData.withFont(base: font, bold: fontBold),
        header: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 8),
          margin: const pw.EdgeInsets.only(bottom: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.75),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${quiz.subject} • ${quiz.grade}',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.Text(
                'Classroom Quiz',
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
            ],
          ),
        ),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 10),
          child: pw.Text(
            'Page ${context.pageNumber} of ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey600),
          ),
        ),
        build: (context) {
          final widgets = <pw.Widget>[
            pw.Text(
              quiz.title,
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.purple900,
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('Name: ____________________________',
                    style: const pw.TextStyle(fontSize: 11)),
                pw.Text('Date: ____________',
                    style: const pw.TextStyle(fontSize: 11)),
              ],
            ),
            pw.SizedBox(height: 16),
          ];

          for (final q in quiz.questions) {
            widgets.add(
              pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 14),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      '${q.questionNumber}. ${q.question}',
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 6),
                    if (q.options.isNotEmpty)
                      ...q.options.asMap().entries.map((entry) {
                        final letter = String.fromCharCode(65 + entry.key);
                        return pw.Padding(
                          padding: const pw.EdgeInsets.only(left: 14, bottom: 4),
                          child: pw.Row(
                            children: [
                              pw.Container(
                                width: 12,
                                height: 12,
                                decoration: pw.BoxDecoration(
                                  border: pw.Border.all(
                                    color: PdfColors.grey700,
                                    width: 1,
                                  ),
                                  borderRadius: pw.BorderRadius.circular(2),
                                ),
                              ),
                              pw.SizedBox(width: 8),
                              pw.Expanded(
                                child: pw.Text(
                                  '$letter) ${entry.value}',
                                  style: const pw.TextStyle(fontSize: 11),
                                ),
                              ),
                            ],
                          ),
                        );
                      })
                    else
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(left: 14, top: 8),
                        child: pw.Column(
                          children: [
                            pw.Container(
                              height: 18,
                              decoration: const pw.BoxDecoration(
                                border: pw.Border(
                                  bottom: pw.BorderSide(color: PdfColors.grey500),
                                ),
                              ),
                            ),
                            pw.Container(
                              height: 18,
                              decoration: const pw.BoxDecoration(
                                border: pw.Border(
                                  bottom: pw.BorderSide(color: PdfColors.grey500),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            );
          }

          return widgets;
        },
      ),
    );

    if (includeAnswerKey && quiz.questions.isNotEmpty) {
      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          theme: pw.ThemeData.withFont(base: font, bold: fontBold),
          build: (context) => [
            pw.Text(
              'Teacher Answer Key — ${quiz.title}',
              style: pw.TextStyle(
                fontSize: 16,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.purple900,
              ),
            ),
            pw.SizedBox(height: 12),
            ...quiz.questions.map(
              (q) => pw.Container(
                margin: const pw.EdgeInsets.only(bottom: 10),
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Q${q.questionNumber}: ${q.correctAnswerText}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (q.explanation.isNotEmpty) ...[
                      pw.SizedBox(height: 2),
                      pw.Text(
                        q.explanation,
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return pdf.save();
  }

  static Future<void> printQuiz(
    QuizModel quiz, {
    bool includeAnswerKey = true,
  }) async {
    final bytes = await buildPdfBytes(quiz, includeAnswerKey: includeAnswerKey);
    await Printing.layoutPdf(
      name: '${quiz.title.replaceAll(' ', '_')}_Quiz.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static Future<void> shareQuiz(
    QuizModel quiz, {
    bool includeAnswerKey = true,
  }) async {
    final bytes = await buildPdfBytes(quiz, includeAnswerKey: includeAnswerKey);
    await Printing.sharePdf(
      bytes: bytes,
      filename: '${quiz.title.replaceAll(' ', '_')}_Quiz.pdf',
    );
  }
}
