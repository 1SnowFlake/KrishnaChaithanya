import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slkc_app/core/constants/app_constants.dart';
import 'package:slkc_app/core/supabase/supabase_config.dart';
import 'package:slkc_app/features/teaching_tools/data/repositories/teaching_tools_repository.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/ai_content_item_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/lesson_plan_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/quiz_model.dart';
import 'package:slkc_app/features/teaching_tools/domain/models/worksheet_model.dart';

/// Provides singleton instance of [TeachingToolsRepository].
final teachingToolsRepositoryProvider = Provider<TeachingToolsRepository>((ref) {
  return TeachingToolsRepository(SupabaseConfig.client);
});

/// State for the Lesson Plan generation flow.
class LessonPlanState {
  final bool isGenerating;
  final bool isSaving;
  final String? errorMessage;
  final LessonPlanModel? lessonPlan;
  final String? savedId;

  const LessonPlanState({
    this.isGenerating = false,
    this.isSaving = false,
    this.errorMessage,
    this.lessonPlan,
    this.savedId,
  });

  LessonPlanState copyWith({
    bool? isGenerating,
    bool? isSaving,
    String? errorMessage,
    LessonPlanModel? lessonPlan,
    String? savedId,
    bool clearError = false,
  }) {
    return LessonPlanState(
      isGenerating: isGenerating ?? this.isGenerating,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lessonPlan: lessonPlan ?? this.lessonPlan,
      savedId: savedId ?? this.savedId,
    );
  }
}

/// Notifier managing Lesson Plan generation, editing, and saving.
class LessonPlanNotifier extends StateNotifier<LessonPlanState> {
  final TeachingToolsRepository _repository;

  LessonPlanNotifier(this._repository) : super(const LessonPlanState());

  /// Generates a structured special-education lesson plan via the Edge Function.
  Future<void> generate({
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
    state = state.copyWith(isGenerating: true, clearError: true);
    try {
      final plan = await _repository.generateLessonPlan(
        subject: subject,
        topic: topic,
        grade: grade,
        durationMinutes: durationMinutes,
        language: language,
        learnerNeeds: learnerNeeds,
        learningObjectives: learningObjectives,
        materialsAvailable: materialsAvailable,
        classSize: classSize,
      );
      state = state.copyWith(isGenerating: false, lessonPlan: plan);
    } catch (e) {
      state = state.copyWith(
        isGenerating: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Sets an existing plan (e.g. when editing or loading from library).
  void setPlan(LessonPlanModel plan) {
    state = state.copyWith(lessonPlan: plan, savedId: plan.id, clearError: true);
  }

  /// Updates current in-memory plan (during teacher inline edits).
  void updatePlan(LessonPlanModel updatedPlan) {
    state = state.copyWith(lessonPlan: updatedPlan);
  }

  /// Persists or updates the plan in the `ai_content` table.
  Future<String?> save({String? classId}) async {
    final current = state.lessonPlan;
    if (current == null) return null;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      if (state.savedId != null) {
        // Update existing row
        await _repository.updateContent(
          id: state.savedId!,
          title: current.title,
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(isSaving: false);
        return state.savedId;
      } else {
        // Insert new row
        final newId = await _repository.saveContent(
          type: AppConstants.contentTypeLessonPlan,
          title: current.title,
          subject: current.subject,
          grade: current.grade,
          language: current.language,
          learnerNeeds: current.accommodations.map((a) => a.need).toList(),
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(
          isSaving: false,
          savedId: newId,
          lessonPlan: current.copyWith(id: newId, classId: classId),
        );
        return newId;
      }
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return null;
    }
  }

  void clear() {
    state = const LessonPlanState();
  }
}

final lessonPlanProvider =
    StateNotifierProvider<LessonPlanNotifier, LessonPlanState>((ref) {
  return LessonPlanNotifier(ref.watch(teachingToolsRepositoryProvider));
});

// ═════════════════════════════════════════════════════════════
// WORKSHEET STATE & NOTIFIER
// ═════════════════════════════════════════════════════════════

/// State for the Accessible Worksheet generation, editing, and export flow.
class WorksheetState {
  final bool isGenerating;
  final bool isSaving;
  final int? regeneratingQuestionNumber;
  final String? errorMessage;
  final WorksheetModel? worksheet;
  final String? savedId;

  const WorksheetState({
    this.isGenerating = false,
    this.isSaving = false,
    this.regeneratingQuestionNumber,
    this.errorMessage,
    this.worksheet,
    this.savedId,
  });

  WorksheetState copyWith({
    bool? isGenerating,
    bool? isSaving,
    int? regeneratingQuestionNumber,
    bool clearRegenerating = false,
    String? errorMessage,
    bool clearError = false,
    WorksheetModel? worksheet,
    String? savedId,
    bool clearSavedId = false,
  }) {
    return WorksheetState(
      isGenerating: isGenerating ?? this.isGenerating,
      isSaving: isSaving ?? this.isSaving,
      regeneratingQuestionNumber: clearRegenerating
          ? null
          : (regeneratingQuestionNumber ?? this.regeneratingQuestionNumber),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      worksheet: worksheet ?? this.worksheet,
      savedId: clearSavedId ? null : (savedId ?? this.savedId),
    );
  }
}

/// Notifier managing Worksheet generation, question-level editing, and persistence.
class WorksheetNotifier extends StateNotifier<WorksheetState> {
  final TeachingToolsRepository _repository;

  WorksheetNotifier(this._repository) : super(const WorksheetState());

  Future<void> generate({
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
    state = state.copyWith(
      isGenerating: true,
      clearError: true,
      clearSavedId: true,
    );
    try {
      final ws = await _repository.generateWorksheet(
        subject: subject,
        topic: topic,
        grade: grade,
        numberOfQuestions: numberOfQuestions,
        questionTypes: questionTypes,
        difficulty: difficulty,
        language: language,
        learnerNeeds: learnerNeeds,
        isLargePrint: isLargePrint,
        includePictureBoxes: includePictureBoxes,
      );
      state = state.copyWith(isGenerating: false, worksheet: ws);
    } catch (e) {
      state = state.copyWith(
        isGenerating: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void setWorksheet(WorksheetModel worksheet) {
    state = state.copyWith(
      worksheet: worksheet.renumberedAndSynced(),
      savedId: worksheet.id,
      clearError: true,
    );
  }

  void updateWorksheet(WorksheetModel updated) {
    state = state.copyWith(worksheet: updated.renumberedAndSynced());
  }

  /// Replaces a question at [sectionIndex]/[questionIndex] and syncs answer keys.
  void editQuestion(
    int sectionIndex,
    int questionIndex,
    WorksheetQuestionModel updatedQuestion,
  ) {
    final current = state.worksheet;
    if (current == null) return;

    final newSections = [...current.sections];
    final targetSection = newSections[sectionIndex];
    final newQuestions = [...targetSection.questions];
    newQuestions[questionIndex] = updatedQuestion;
    newSections[sectionIndex] = targetSection.copyWith(questions: newQuestions);

    state = state.copyWith(
      worksheet: current.copyWith(sections: newSections).renumberedAndSynced(),
    );
  }

  /// Removes a question from a section and renumbers remaining questions.
  void deleteQuestion(int sectionIndex, int questionIndex) {
    final current = state.worksheet;
    if (current == null) return;
    if (current.totalQuestions <= 1) return; // Keep at least 1 question

    final newSections = [...current.sections];
    final targetSection = newSections[sectionIndex];
    final newQuestions = [...targetSection.questions]..removeAt(questionIndex);

    if (newQuestions.isEmpty) {
      newSections.removeAt(sectionIndex);
    } else {
      newSections[sectionIndex] = targetSection.copyWith(questions: newQuestions);
    }

    state = state.copyWith(
      worksheet: current.copyWith(sections: newSections).renumberedAndSynced(),
    );
  }

  /// Moves a question up (`delta = -1`) or down (`delta = 1`) within its section.
  void moveQuestion(int sectionIndex, int questionIndex, int delta) {
    final current = state.worksheet;
    if (current == null) return;

    final targetIndex = questionIndex + delta;
    final questions = [...current.sections[sectionIndex].questions];
    if (targetIndex < 0 || targetIndex >= questions.length) return;

    final item = questions.removeAt(questionIndex);
    questions.insert(targetIndex, item);

    final newSections = [...current.sections];
    newSections[sectionIndex] =
        newSections[sectionIndex].copyWith(questions: questions);

    state = state.copyWith(
      worksheet: current.copyWith(sections: newSections).renumberedAndSynced(),
    );
  }

  /// Regenerates a single question using the Edge Function and swaps it in place.
  Future<void> regenerateQuestion(int sectionIndex, int questionIndex) async {
    final current = state.worksheet;
    if (current == null) return;

    final targetQ = current.sections[sectionIndex].questions[questionIndex];
    state = state.copyWith(
      regeneratingQuestionNumber: targetQ.questionNumber,
      clearError: true,
    );

    try {
      final replacement = await _repository.regenerateWorksheetQuestion(
        worksheet: current,
        targetQuestion: targetQ,
      );

      final latest = state.worksheet ?? current;
      final newSections = [...latest.sections];
      final newQuestions = [...newSections[sectionIndex].questions];
      if (questionIndex < newQuestions.length) {
        newQuestions[questionIndex] = replacement;
        newSections[sectionIndex] =
            newSections[sectionIndex].copyWith(questions: newQuestions);
      }

      state = state.copyWith(
        clearRegenerating: true,
        worksheet: latest.copyWith(sections: newSections).renumberedAndSynced(),
      );
    } catch (e) {
      state = state.copyWith(
        clearRegenerating: true,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  /// Saves or updates the worksheet in `ai_content`.
  Future<String?> save({String? classId}) async {
    final current = state.worksheet;
    if (current == null) return null;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      if (state.savedId != null) {
        await _repository.updateContent(
          id: state.savedId!,
          title: current.title,
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(isSaving: false);
        return state.savedId;
      } else {
        final newId = await _repository.saveContent(
          type: AppConstants.contentTypeWorksheet,
          title: current.title,
          subject: current.subject,
          grade: current.grade,
          language: current.language,
          learnerNeeds: current.learnerNeeds,
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(
          isSaving: false,
          savedId: newId,
          worksheet: current.copyWith(id: newId, classId: classId),
        );
        return newId;
      }
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return null;
    }
  }

  void clear() {
    state = const WorksheetState();
  }
}

final worksheetProvider =
    StateNotifierProvider<WorksheetNotifier, WorksheetState>((ref) {
  return WorksheetNotifier(ref.watch(teachingToolsRepositoryProvider));
});

// ═════════════════════════════════════════════════════════════
// QUIZ STATE & NOTIFIER
// ═════════════════════════════════════════════════════════════

/// State for Classroom Quiz generation, editing, and persistence.
class QuizState {
  final bool isGenerating;
  final bool isSaving;
  final String? errorMessage;
  final QuizModel? quiz;
  final String? savedId;

  const QuizState({
    this.isGenerating = false,
    this.isSaving = false,
    this.errorMessage,
    this.quiz,
    this.savedId,
  });

  QuizState copyWith({
    bool? isGenerating,
    bool? isSaving,
    String? errorMessage,
    bool clearError = false,
    QuizModel? quiz,
    String? savedId,
    bool clearSavedId = false,
  }) {
    return QuizState(
      isGenerating: isGenerating ?? this.isGenerating,
      isSaving: isSaving ?? this.isSaving,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      quiz: quiz ?? this.quiz,
      savedId: clearSavedId ? null : (savedId ?? this.savedId),
    );
  }
}

/// Notifier managing Classroom Quiz generation, editing, and saving.
class QuizNotifier extends StateNotifier<QuizState> {
  final TeachingToolsRepository _repository;

  QuizNotifier(this._repository) : super(const QuizState());

  Future<void> generate({
    required String subject,
    required String topic,
    required String grade,
    required int numberOfQuestions,
    required String difficulty,
    required String language,
    required List<String> learnerNeeds,
    int? timeLimitMinutes,
  }) async {
    state = state.copyWith(
      isGenerating: true,
      clearError: true,
      clearSavedId: true,
    );
    try {
      final quiz = await _repository.generateQuiz(
        subject: subject,
        topic: topic,
        grade: grade,
        numberOfQuestions: numberOfQuestions,
        difficulty: difficulty,
        language: language,
        learnerNeeds: learnerNeeds,
        timeLimitMinutes: timeLimitMinutes,
      );
      state = state.copyWith(isGenerating: false, quiz: quiz);
    } catch (e) {
      state = state.copyWith(
        isGenerating: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  void setQuiz(QuizModel quiz) {
    state = state.copyWith(
      quiz: quiz.renumbered(),
      savedId: quiz.id,
      clearError: true,
    );
  }

  void updateQuiz(QuizModel updated) {
    state = state.copyWith(quiz: updated.renumbered());
  }

  void editQuestion(int index, QuizQuestionModel updatedQuestion) {
    final current = state.quiz;
    if (current == null || index < 0 || index >= current.questions.length) return;
    final list = [...current.questions];
    list[index] = updatedQuestion;
    state = state.copyWith(quiz: current.copyWith(questions: list).renumbered());
  }

  void deleteQuestion(int index) {
    final current = state.quiz;
    if (current == null || current.questions.length <= 1) return;
    final list = [...current.questions]..removeAt(index);
    state = state.copyWith(quiz: current.copyWith(questions: list).renumbered());
  }

  Future<String?> save({String? classId}) async {
    final current = state.quiz;
    if (current == null) return null;

    state = state.copyWith(isSaving: true, clearError: true);
    try {
      if (state.savedId != null) {
        await _repository.updateContent(
          id: state.savedId!,
          title: current.title,
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(isSaving: false);
        return state.savedId;
      } else {
        final newId = await _repository.saveContent(
          type: AppConstants.contentTypeQuiz,
          title: current.title,
          subject: current.subject,
          grade: current.grade,
          language: current.language,
          learnerNeeds: current.learnerNeeds,
          content: current.toContentJson(),
          classId: classId,
        );
        state = state.copyWith(
          isSaving: false,
          savedId: newId,
          quiz: current.copyWith(id: newId, classId: classId),
        );
        return newId;
      }
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return null;
    }
  }

  void clear() {
    state = const QuizState();
  }
}

final quizProvider = StateNotifierProvider<QuizNotifier, QuizState>((ref) {
  return QuizNotifier(ref.watch(teachingToolsRepositoryProvider));
});

// ═════════════════════════════════════════════════════════════
// TEACHING LIBRARY STATE & NOTIFIER
// ═════════════════════════════════════════════════════════════

/// State for My Teaching Library.
class TeachingLibraryState {
  final bool isLoading;
  final String? errorMessage;
  final List<AiContentItemModel> items;

  const TeachingLibraryState({
    this.isLoading = false,
    this.errorMessage,
    this.items = const [],
  });

  TeachingLibraryState copyWith({
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    List<AiContentItemModel>? items,
  }) {
    return TeachingLibraryState(
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      items: items ?? this.items,
    );
  }
}

/// Notifier managing saved teaching materials in `ai_content`.
class TeachingLibraryNotifier extends StateNotifier<TeachingLibraryState> {
  final TeachingToolsRepository _repository;

  TeachingLibraryNotifier(this._repository)
      : super(const TeachingLibraryState());

  Future<void> loadLibrary({String? type}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final items = await _repository.fetchLibrary(type: type);
      state = state.copyWith(isLoading: false, items: items);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<bool> attachToClass(String id, String? classId) async {
    try {
      await _repository.attachToClass(id, classId);
      final updated = state.items.map((item) {
        if (item.id != id) return item;
        return item.copyWith(
          classId: classId,
          clearClassId: classId == null,
          updatedAt: DateTime.now(),
        );
      }).toList();
      state = state.copyWith(items: updated);
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<bool> deleteItem(String id) async {
    try {
      await _repository.deleteContent(id);
      state = state.copyWith(
        items: state.items.where((item) => item.id != id).toList(),
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }
}

final teachingLibraryProvider =
    StateNotifierProvider<TeachingLibraryNotifier, TeachingLibraryState>((ref) {
  return TeachingLibraryNotifier(ref.watch(teachingToolsRepositoryProvider));
});
