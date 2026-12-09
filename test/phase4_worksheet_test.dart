import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:slkc_app/features/teaching_tools/data/services/worksheet_pdf_service.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

void main() {
  group('Phase 4: Accessible Worksheet Model & PDF Export', () {
    final sampleJson = <String, dynamic>{
      'title': 'Counting 1 to 10 Practice',
      'subject': 'Mathematics',
      'grade': 'Grade 1',
      'language': 'English',
      'isLargePrintFriendly': true,
      'instructions': 'Take your time and circle or write each answer.',
      'sections': [
        {
          'sectionTitle': 'Part A: Warm-Up',
          'instructions': 'Look carefully and answer.',
          'questions': [
            {
              'questionNumber': 1,
              'type': 'fill_in_the_blanks',
              'prompt': '1, 2, ___, 4, 5',
              'answerSpaceLines': 1,
              'hint': 'What comes right after 2?',
              'answer': '3',
            },
            {
              'questionNumber': 2,
              'type': 'circle_or_tick',
              'prompt': 'Tick the bigger number:',
              'options': ['3', '8'],
              'answer': '8',
            },
            {
              'questionNumber': 3,
              'type': 'match_the_following',
              'prompt': 'Match the number to the word:',
              'matchingPairs': [
                {'left': '1', 'right': 'One'},
                {'left': '2', 'right': 'Two'},
              ],
              'answer': '1 -> One; 2 -> Two',
            },
            {
              'questionNumber': 4,
              'type': 'drawing_prompt',
              'prompt': 'Draw 4 happy stars in the box.',
              'answer': 'Drawing with 4 stars',
            },
          ],
        },
      ],
      'answerKey': [
        {'questionNumber': 1, 'answer': '3', 'explanation': '3 follows 2.'},
        {'questionNumber': 2, 'answer': '8', 'explanation': '8 is larger than 3.'},
        {'questionNumber': 3, 'answer': '1 -> One; 2 -> Two'},
        {'questionNumber': 4, 'answer': 'Drawing with 4 stars'},
      ],
      'teacherNotes': 'Use tactile counters if student needs visual support.',
    };

    test('1. Parses WorksheetModel and preserves all 7 supported question types', () {
      final ws = WorksheetModel.fromMap(sampleJson);

      expect(ws.title, 'Counting 1 to 10 Practice');
      expect(ws.isLargePrintFriendly, isTrue);
      expect(ws.totalQuestions, 4);
      expect(ws.answerKey.length, 4);
      expect(WorksheetQuestionTypes.all.length, 7);

      final roundtrip = WorksheetModel.fromMap(ws.toContentJson());
      expect(roundtrip.title, ws.title);
      expect(roundtrip.sections.first.questions[2].matchingPairs.length, 2);
    });

    test('2. Reordering and deleting questions renumbers and syncs Answer Key', () {
      final ws = WorksheetModel.fromMap(sampleJson);
      final qList = [...ws.sections.first.questions];

      // Move Q2 before Q1 and remove original Q3
      final moved = qList.removeAt(1);
      qList.insert(0, moved);
      qList.removeAt(2); // removes matching question

      final updated = ws.copyWith(
        sections: [ws.sections.first.copyWith(questions: qList)],
      ).renumberedAndSynced();

      expect(updated.totalQuestions, 3);
      expect(updated.sections.first.questions[0].questionNumber, 1);
      expect(updated.sections.first.questions[0].answer, '8');
      expect(updated.sections.first.questions[1].questionNumber, 2);
      expect(updated.sections.first.questions[1].answer, '3');
      expect(updated.answerKey.length, 3);
      expect(updated.answerKey[0].questionNumber, 1);
      expect(updated.answerKey[0].answer, '8');
    });

    test('3. Generates A4 PDF bytes with and without separate Answer Key page', () async {
      final ws = WorksheetModel.fromMap(sampleJson, includePictureBoxes: true);

      final withKey = await WorksheetPdfService.buildPdfBytes(
        ws,
        includeAnswerKey: true,
      );
      final withoutKey = await WorksheetPdfService.buildPdfBytes(
        ws,
        includeAnswerKey: false,
      );

      // Verify valid PDF header (%PDF-)
      expect(utf8.decode(withKey.sublist(0, 5)), '%PDF-');
      expect(utf8.decode(withoutKey.sublist(0, 5)), '%PDF-');

      // Worksheet with answer key page must be larger than student-only sheet
      expect(withKey.length, greaterThan(withoutKey.length));
    });
  });
}
