import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/lesson_plan_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

/// Represents a saved row from the `ai_content` table in My Teaching Library.
class AiContentItemModel {
  final String id;
  final String type;
  final String title;
  final String subject;
  final String grade;
  final String language;
  final List<String> learnerNeeds;
  final Map<String, dynamic> content;
  final String? classId;
  final String createdBy;
  final bool isShared;
  final DateTime createdAt;
  final DateTime updatedAt;

  const AiContentItemModel({
    required this.id,
    required this.type,
    required this.title,
    required this.subject,
    required this.grade,
    required this.language,
    required this.learnerNeeds,
    required this.content,
    this.classId,
    required this.createdBy,
    this.isShared = false,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AiContentItemModel.fromRow(Map<String, dynamic> row) {
    final rawContent = row['content'];
    final contentMap = rawContent is Map<String, dynamic>
        ? rawContent
        : Map<String, dynamic>.from(rawContent as Map? ?? const {});

    return AiContentItemModel(
      id: row['id'] as String,
      type: row['type'] as String? ?? AppConstants.contentTypeLessonPlan,
      title: row['title'] as String? ?? 'Untitled Material',
      subject: row['subject'] as String? ?? 'General',
      grade: row['grade'] as String? ?? '',
      language: row['language'] as String? ?? 'English',
      learnerNeeds: (row['learner_needs'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      content: contentMap,
      classId: row['class_id'] as String?,
      createdBy: row['created_by'] as String? ?? '',
      isShared: row['is_shared'] as bool? ?? false,
      createdAt: DateTime.tryParse(row['created_at'] as String? ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(row['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  bool get isLessonPlan => type == AppConstants.contentTypeLessonPlan;
  bool get isWorksheet => type == AppConstants.contentTypeWorksheet;
  bool get isQuiz => type == AppConstants.contentTypeQuiz;

  LessonPlanModel toLessonPlan() {
    return LessonPlanModel.fromMap(
      content,
      id: id,
      classId: classId,
      isShared: isShared,
    );
  }

  WorksheetModel toWorksheet() {
    return WorksheetModel.fromMap(
      content,
      id: id,
      learnerNeeds: learnerNeeds,
      classId: classId,
      isShared: isShared,
    );
  }

  QuizModel toQuiz() {
    return QuizModel.fromMap(
      content,
      id: id,
      learnerNeeds: learnerNeeds,
      classId: classId,
      isShared: isShared,
    );
  }

  AiContentItemModel copyWith({
    String? title,
    String? classId,
    bool clearClassId = false,
    bool? isShared,
    DateTime? updatedAt,
  }) {
    return AiContentItemModel(
      id: id,
      type: type,
      title: title ?? this.title,
      subject: subject,
      grade: grade,
      language: language,
      learnerNeeds: learnerNeeds,
      content: content,
      classId: clearClassId ? null : (classId ?? this.classId),
      createdBy: createdBy,
      isShared: isShared ?? this.isShared,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
