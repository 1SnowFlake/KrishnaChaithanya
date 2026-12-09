import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/ai_content_item_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/lesson_plan_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

/// Repository responsible for AI Teaching Tools generation and persistence.
class TeachingToolsRepository {
  final SupabaseClient _supabase;

  TeachingToolsRepository(this._supabase);

  /// Shared Edge Function invocation helper with standardized error mapping.
  Future<Map<String, dynamic>> _invokeContentGenerator(
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _supabase.functions.invoke(
        AppConstants.fnGenerateContent,
        body: payload,
      );

      final data = response.data;
      if (data == null || data['content'] == null) {
        throw Exception(
          'The AI generator returned an empty response. Please try again.',
        );
      }

      return data['content'] as Map<String, dynamic>;
    } on FunctionException catch (e) {
      final details = e.details;
      if (details is Map && details['error'] != null) {
        throw Exception(details['error'].toString());
      }
      if (e.status == 429) {
        throw Exception(
          'Daily generation limit reached. Free quotas reset at midnight. Please try again tomorrow.',
        );
      }
      throw Exception(e.reasonPhrase ?? 'AI generation failed (${e.status}).');
    } catch (e) {
      if (e is Exception) rethrow;
      throw Exception('Network error during generation: $e');
    }
  }

  /// Invokes the `generate-content` Supabase Edge Function to generate a Lesson Plan.
  Future<LessonPlanModel> generateLessonPlan({
    required String subject,
    required String topic,
    required String grade,
    required int durationMinutes,
    required String language,
    required List<String> learnerNeeds,
    String? learningObjectives,
    String? materialsAvailable,
    int? classSize,
  }) async {
    final contentMap = await _invokeContentGenerator({
      'type': AppConstants.contentTypeLessonPlan,
      'subject': subject.trim(),
      'topic': topic.trim(),
      'grade': grade.trim(),
      'durationMinutes': durationMinutes,
      'language': language.trim(),
      'learnerNeeds': learnerNeeds,
      if (learningObjectives != null && learningObjectives.trim().isNotEmpty)
        'learningObjectives': learningObjectives.trim(),
      if (materialsAvailable != null && materialsAvailable.trim().isNotEmpty)
        'materialsAvailable': materialsAvailable.trim(),
      'classSize': ?classSize,
    });
    return LessonPlanModel.fromMap(contentMap);
  }

  /// Invokes the `generate-content` Edge Function to generate an accessible Worksheet.
  Future<WorksheetModel> generateWorksheet({
    required String subject,
    required String topic,
    required String grade,
    required int numberOfQuestions,
    required List<String> questionTypes,
    required String difficulty,
    required String language,
    required List<String> learnerNeeds,
    required bool isLargePrint,
    bool includePictureBoxes = false,
  }) async {
    final contentMap = await _invokeContentGenerator({
      'type': AppConstants.contentTypeWorksheet,
      'subject': subject.trim(),
      'topic': topic.trim(),
      'grade': grade.trim(),
      'numberOfQuestions': numberOfQuestions,
      'questionTypes': questionTypes,
      'difficulty': difficulty,
      'language': language.trim(),
      'learnerNeeds': learnerNeeds,
      'isLargePrint': isLargePrint,
    });

    return WorksheetModel.fromMap(
      contentMap,
      difficulty: difficulty,
      learnerNeeds: learnerNeeds,
      includePictureBoxes: includePictureBoxes,
    );
  }

  /// Regenerates a single worksheet question using the existing worksheet parameters.
  Future<WorksheetQuestionModel> regenerateWorksheetQuestion({
    required WorksheetModel worksheet,
    required WorksheetQuestionModel targetQuestion,
  }) async {
    final regenerated = await generateWorksheet(
      subject: worksheet.subject,
      topic: '${worksheet.title} (alternative question variation)',
      grade: worksheet.grade,
      numberOfQuestions: 1,
      questionTypes: [targetQuestion.type],
      difficulty: worksheet.difficulty,
      language: worksheet.language,
      learnerNeeds: worksheet.learnerNeeds,
      isLargePrint: worksheet.isLargePrintFriendly,
      includePictureBoxes: worksheet.includePictureBoxes,
    );

    if (regenerated.sections.isEmpty ||
        regenerated.sections.first.questions.isEmpty) {
      throw Exception('Unable to regenerate question. Please try again.');
    }

    final replacement = regenerated.sections.first.questions.first;
    final matchingExplanation = regenerated.answerKey.isNotEmpty
        ? regenerated.answerKey.first.explanation
        : replacement.explanation;

    return replacement.copyWith(
      questionNumber: targetQuestion.questionNumber,
      explanation: matchingExplanation,
    );
  }

  /// Invokes the `generate-content` Edge Function to generate a Classroom Quiz.
  Future<QuizModel> generateQuiz({
    required String subject,
    required String topic,
    required String grade,
    required int numberOfQuestions,
    required String difficulty,
    required String language,
    required List<String> learnerNeeds,
    int? timeLimitMinutes,
  }) async {
    final contentMap = await _invokeContentGenerator({
      'type': AppConstants.contentTypeQuiz,
      'subject': subject.trim(),
      'topic': topic.trim(),
      'grade': grade.trim(),
      'numberOfQuestions': numberOfQuestions,
      'difficulty': difficulty,
      'language': language.trim(),
      'learnerNeeds': learnerNeeds,
      if (timeLimitMinutes != null && timeLimitMinutes > 0)
        'timeLimitMinutes': timeLimitMinutes,
    });

    return QuizModel.fromMap(
      contentMap,
      difficulty: difficulty,
      learnerNeeds: learnerNeeds,
    );
  }

  /// Fetches saved teaching materials from `ai_content` (own + shared by admin).
  Future<List<AiContentItemModel>> fetchLibrary({
    String? type,
    String? classId,
  }) async {
    var query = _supabase.from(AppConstants.tableAiContent).select();

    if (type != null && type.isNotEmpty) {
      query = query.eq('type', type);
    }
    if (classId != null && classId.isNotEmpty) {
      query = query.eq('class_id', classId);
    }

    final rows = await query.order('updated_at', ascending: false);
    return (rows as List<dynamic>)
        .map((r) => AiContentItemModel.fromRow(r as Map<String, dynamic>))
        .toList();
  }

  /// Attaches or detaches a saved teaching material to/from a class.
  Future<void> attachToClass(String id, String? classId) async {
    await _supabase.from(AppConstants.tableAiContent).update({
      'class_id': classId,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', id);
  }

  /// Saves a teaching item (Lesson Plan, Worksheet, Quiz) to the `ai_content` table.
  Future<String> saveContent({
    required String type,
    required String title,
    required String subject,
    required String grade,
    required String language,
    required List<String> learnerNeeds,
    required Map<String, dynamic> content,
    String? classId,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw Exception('You must be signed in to save teaching materials.');
    }

    final row = await _supabase.from(AppConstants.tableAiContent).insert({
      'type': type,
      'title': title.trim(),
      'subject': subject.trim(),
      'grade': grade.trim(),
      'language': language.trim(),
      'learner_needs': learnerNeeds,
      'content': content,
      'class_id': classId,
      'created_by': user.id,
      'is_shared': false,
    }).select('id').single();

    return row['id'] as String;
  }

  /// Updates an existing teaching item in the `ai_content` table.
  Future<void> updateContent({
    required String id,
    required String title,
    required Map<String, dynamic> content,
    String? classId,
    bool? isShared,
  }) async {
    final updateData = <String, dynamic>{
      'title': title.trim(),
      'content': content,
      'updated_at': DateTime.now().toIso8601String(),
    };
    if (classId != null) updateData['class_id'] = classId;
    if (isShared != null) updateData['is_shared'] = isShared;

    await _supabase
        .from(AppConstants.tableAiContent)
        .update(updateData)
        .eq('id', id);
  }

  /// Deletes a teaching item by its ID.
  Future<void> deleteContent(String id) async {
    await _supabase.from(AppConstants.tableAiContent).delete().eq('id', id);
  }
}
