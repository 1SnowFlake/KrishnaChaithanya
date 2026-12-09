/// Supported worksheet question types matching the Edge Function schema.
class WorksheetQuestionTypes {
  WorksheetQuestionTypes._();

  static const String fillInTheBlanks = 'fill_in_the_blanks';
  static const String matchTheFollowing = 'match_the_following';
  static const String trueFalse = 'true_false';
  static const String shortAnswer = 'short_answer';
  static const String circleOrTick = 'circle_or_tick';
  static const String traceAndWrite = 'trace_and_write';
  static const String drawingPrompt = 'drawing_prompt';

  static const Map<String, String> labels = {
    fillInTheBlanks: 'Fill in the Blanks',
    matchTheFollowing: 'Match the Following',
    trueFalse: 'True / False',
    shortAnswer: 'Short Answer',
    circleOrTick: 'Circle / Tick',
    drawingPrompt: 'Drawing Prompt',
  };

  static const List<String> all = [
    fillInTheBlanks,
    matchTheFollowing,
    trueFalse,
    shortAnswer,
    circleOrTick,
    drawingPrompt,
  ];
}

/// Pair of items for a "Match the Following" worksheet question.
class MatchingPairModel {
  final String left;
  final String right;

  const MatchingPairModel({
    required this.left,
    required this.right,
  });

  factory MatchingPairModel.fromMap(Map<String, dynamic> map) {
    return MatchingPairModel(
      left: map['left'] as String? ?? '',
      right: map['right'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'left': left,
        'right': right,
      };

  MatchingPairModel copyWith({String? left, String? right}) {
    return MatchingPairModel(
      left: left ?? this.left,
      right: right ?? this.right,
    );
  }
}

/// A single question inside a worksheet section.
class WorksheetQuestionModel {
  final int questionNumber;
  final String type;
  final String prompt;
  final List<String> options;
  final List<MatchingPairModel> matchingPairs;
  final int answerSpaceLines;
  final String? picturePromptUrl;
  final String? hint;
  final String answer;
  final String? explanation;

  const WorksheetQuestionModel({
    required this.questionNumber,
    required this.type,
    required this.prompt,
    this.options = const [],
    this.matchingPairs = const [],
    this.answerSpaceLines = 2,
    this.picturePromptUrl,
    this.hint,
    required this.answer,
    this.explanation,
  });

  factory WorksheetQuestionModel.fromMap(Map<String, dynamic> map) {
    return WorksheetQuestionModel(
      questionNumber: (map['questionNumber'] as num?)?.toInt() ?? 1,
      type: map['type'] as String? ?? WorksheetQuestionTypes.shortAnswer,
      prompt: map['prompt'] as String? ?? '',
      options: (map['options'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      matchingPairs: _parseMatchingPairs(map['matchingPairs']),
      answerSpaceLines: (map['answerSpaceLines'] as num?)?.toInt() ?? 2,
      picturePromptUrl: map['picturePromptUrl'] as String?,
      hint: map['hint'] as String?,
      answer: map['answer'] as String? ?? '',
      explanation: map['explanation'] as String?,
    );
  }

  static List<MatchingPairModel> _parseMatchingPairs(dynamic raw) {
    if (raw is! List) return const [];
    final pairs = <MatchingPairModel>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final pair = MatchingPairModel.fromMap(item);
        if (pair.left.isNotEmpty || pair.right.isNotEmpty) pairs.add(pair);
      } else if (item is Map) {
        final pair = MatchingPairModel.fromMap(Map<String, dynamic>.from(item));
        if (pair.left.isNotEmpty || pair.right.isNotEmpty) pairs.add(pair);
      } else if (item is String && item.trim().isNotEmpty) {
        final parts = item.split(RegExp(r'\s*(?:->|↔|:|=|-)\s*'));
        if (parts.length >= 2) {
          pairs.add(MatchingPairModel(
            left: parts.first.trim(),
            right: parts.sublist(1).join(' - ').trim(),
          ));
        }
      }
    }
    return pairs;
  }

  Map<String, dynamic> toMap() {
    return {
      'questionNumber': questionNumber,
      'type': type,
      'prompt': prompt,
      if (options.isNotEmpty) 'options': options,
      if (matchingPairs.isNotEmpty)
        'matchingPairs': matchingPairs.map((p) => p.toMap()).toList(),
      'answerSpaceLines': answerSpaceLines,
      if (picturePromptUrl != null && picturePromptUrl!.isNotEmpty)
        'picturePromptUrl': picturePromptUrl,
      if (hint != null && hint!.isNotEmpty) 'hint': hint,
      'answer': answer,
      if (explanation != null && explanation!.isNotEmpty)
        'explanation': explanation,
    };
  }

  WorksheetQuestionModel copyWith({
    int? questionNumber,
    String? type,
    String? prompt,
    List<String>? options,
    List<MatchingPairModel>? matchingPairs,
    int? answerSpaceLines,
    String? picturePromptUrl,
    String? hint,
    String? answer,
    String? explanation,
  }) {
    return WorksheetQuestionModel(
      questionNumber: questionNumber ?? this.questionNumber,
      type: type ?? this.type,
      prompt: prompt ?? this.prompt,
      options: options ?? this.options,
      matchingPairs: matchingPairs ?? this.matchingPairs,
      answerSpaceLines: answerSpaceLines ?? this.answerSpaceLines,
      picturePromptUrl: picturePromptUrl ?? this.picturePromptUrl,
      hint: hint ?? this.hint,
      answer: answer ?? this.answer,
      explanation: explanation ?? this.explanation,
    );
  }
}

/// Logical section grouping questions in a worksheet.
class WorksheetSectionModel {
  final String sectionTitle;
  final String instructions;
  final List<WorksheetQuestionModel> questions;

  const WorksheetSectionModel({
    required this.sectionTitle,
    required this.instructions,
    required this.questions,
  });

  factory WorksheetSectionModel.fromMap(Map<String, dynamic> map) {
    return WorksheetSectionModel(
      sectionTitle: map['sectionTitle'] as String? ?? 'Section',
      instructions: map['instructions'] as String? ?? '',
      questions: (map['questions'] as List<dynamic>?)
              ?.map((q) =>
                  WorksheetQuestionModel.fromMap(q as Map<String, dynamic>))
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toMap() => {
        'sectionTitle': sectionTitle,
        'instructions': instructions,
        'questions': questions.map((q) => q.toMap()).toList(),
      };

  WorksheetSectionModel copyWith({
    String? sectionTitle,
    String? instructions,
    List<WorksheetQuestionModel>? questions,
  }) {
    return WorksheetSectionModel(
      sectionTitle: sectionTitle ?? this.sectionTitle,
      instructions: instructions ?? this.instructions,
      questions: questions ?? this.questions,
    );
  }
}

/// Entry in the separate teacher Answer Key.
class WorksheetAnswerKeyEntry {
  final int questionNumber;
  final String answer;
  final String? explanation;

  const WorksheetAnswerKeyEntry({
    required this.questionNumber,
    required this.answer,
    this.explanation,
  });

  factory WorksheetAnswerKeyEntry.fromMap(Map<String, dynamic> map) {
    return WorksheetAnswerKeyEntry(
      questionNumber: (map['questionNumber'] as num?)?.toInt() ?? 1,
      answer: map['answer'] as String? ?? '',
      explanation: map['explanation'] as String?,
    );
  }

  static List<MatchingPairModel> _parseMatchingPairs(dynamic raw) {
    if (raw is! List) return const [];
    final pairs = <MatchingPairModel>[];
    for (final item in raw) {
      if (item is Map<String, dynamic>) {
        final pair = MatchingPairModel.fromMap(item);
        if (pair.left.isNotEmpty || pair.right.isNotEmpty) pairs.add(pair);
      } else if (item is Map) {
        final pair = MatchingPairModel.fromMap(Map<String, dynamic>.from(item));
        if (pair.left.isNotEmpty || pair.right.isNotEmpty) pairs.add(pair);
      } else if (item is String && item.trim().isNotEmpty) {
        final parts = item.split(RegExp(r'\s*(?:->|↔|:|=|-)\s*'));
        if (parts.length >= 2) {
          pairs.add(MatchingPairModel(
            left: parts.first.trim(),
            right: parts.sublist(1).join(' - ').trim(),
          ));
        }
      }
    }
    return pairs;
  }

  Map<String, dynamic> toMap() => {
        'questionNumber': questionNumber,
        'answer': answer,
        if (explanation != null && explanation!.isNotEmpty)
          'explanation': explanation,
      };
}

/// Domain model representing a complete Special-Education Worksheet.
class WorksheetModel {
  final String? id;
  final String title;
  final String subject;
  final String grade;
  final String language;
  final String difficulty;
  final List<String> learnerNeeds;
  final bool isLargePrintFriendly;
  final bool includePictureBoxes;
  final String instructions;
  final List<WorksheetSectionModel> sections;
  final List<WorksheetAnswerKeyEntry> answerKey;
  final String teacherNotes;
  final String? classId;
  final bool isShared;

  const WorksheetModel({
    this.id,
    required this.title,
    required this.subject,
    required this.grade,
    this.language = 'English',
    this.difficulty = 'mixed',
    this.learnerNeeds = const [],
    this.isLargePrintFriendly = false,
    this.includePictureBoxes = false,
    required this.instructions,
    required this.sections,
    required this.answerKey,
    required this.teacherNotes,
    this.classId,
    this.isShared = false,
  });

  factory WorksheetModel.fromMap(
    Map<String, dynamic> map, {
    String? id,
    String? difficulty,
    List<String>? learnerNeeds,
    bool? includePictureBoxes,
    String? classId,
    bool isShared = false,
  }) {
    final parsedSections = (map['sections'] as List<dynamic>?)
            ?.map((s) =>
                WorksheetSectionModel.fromMap(s as Map<String, dynamic>))
            .toList() ??
        const [];

    final parsedKey = (map['answerKey'] as List<dynamic>?)
            ?.map((a) =>
                WorksheetAnswerKeyEntry.fromMap(a as Map<String, dynamic>))
            .toList() ??
        const [];

    final model = WorksheetModel(
      id: id ?? map['id'] as String?,
      title: map['title'] as String? ?? 'Untitled Worksheet',
      subject: map['subject'] as String? ?? 'General',
      grade: map['grade'] as String? ?? 'All Grades',
      language: map['language'] as String? ?? 'English',
      difficulty: difficulty ?? (map['difficulty'] as String? ?? 'mixed'),
      learnerNeeds: learnerNeeds ??
          (map['learnerNeeds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      isLargePrintFriendly: map['isLargePrintFriendly'] as bool? ?? false,
      includePictureBoxes:
          includePictureBoxes ?? (map['includePictureBoxes'] as bool? ?? false),
      instructions: map['instructions'] as String? ??
          'Read each question carefully and do your best.',
      sections: parsedSections,
      answerKey: parsedKey,
      teacherNotes: map['teacherNotes'] as String? ?? '',
      classId: classId,
      isShared: isShared,
    );

    return model.renumberedAndSynced();
  }

  /// Total question count across all sections.
  int get totalQuestions =>
      sections.fold(0, (sum, sec) => sum + sec.questions.length);

  /// Re-numbers questions sequentially from 1..N across sections and builds a
  /// matching [answerKey] so edits, deletions, and reorders stay consistent.
  WorksheetModel renumberedAndSynced() {
    final existingExplanations = <int, String?>{
      for (final entry in answerKey) entry.questionNumber: entry.explanation,
    };

    var counter = 1;
    final updatedSections = <WorksheetSectionModel>[];
    final updatedAnswerKey = <WorksheetAnswerKeyEntry>[];

    for (final section in sections) {
      final updatedQuestions = <WorksheetQuestionModel>[];
      for (final q in section.questions) {
        final explanation =
            q.explanation ?? existingExplanations[q.questionNumber];
        final renumbered = q.copyWith(
          questionNumber: counter,
          explanation: explanation,
        );
        updatedQuestions.add(renumbered);
        updatedAnswerKey.add(
          WorksheetAnswerKeyEntry(
            questionNumber: counter,
            answer: q.answer.isNotEmpty
                ? q.answer
                : _deriveFallbackAnswer(q),
            explanation: explanation,
          ),
        );
        counter++;
      }
      if (updatedQuestions.isNotEmpty) {
        updatedSections.add(section.copyWith(questions: updatedQuestions));
      }
    }

    return copyWith(
      sections: updatedSections,
      answerKey: updatedAnswerKey,
    );
  }

  static String _deriveFallbackAnswer(WorksheetQuestionModel q) {
    if (q.matchingPairs.isNotEmpty) {
      return q.matchingPairs.map((p) => '${p.left} -> ${p.right}').join('; ');
    }
    return 'Teacher review / open response';
  }

  Map<String, dynamic> toContentJson() {
    return {
      'title': title,
      'subject': subject,
      'grade': grade,
      'language': language,
      'difficulty': difficulty,
      'learnerNeeds': learnerNeeds,
      'isLargePrintFriendly': isLargePrintFriendly,
      'includePictureBoxes': includePictureBoxes,
      'instructions': instructions,
      'sections': sections.map((s) => s.toMap()).toList(),
      'answerKey': answerKey.map((a) => a.toMap()).toList(),
      'teacherNotes': teacherNotes,
    };
  }

  WorksheetModel copyWith({
    String? id,
    String? title,
    String? subject,
    String? grade,
    String? language,
    String? difficulty,
    List<String>? learnerNeeds,
    bool? isLargePrintFriendly,
    bool? includePictureBoxes,
    String? instructions,
    List<WorksheetSectionModel>? sections,
    List<WorksheetAnswerKeyEntry>? answerKey,
    String? teacherNotes,
    String? classId,
    bool? isShared,
  }) {
    return WorksheetModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      grade: grade ?? this.grade,
      language: language ?? this.language,
      difficulty: difficulty ?? this.difficulty,
      learnerNeeds: learnerNeeds ?? this.learnerNeeds,
      isLargePrintFriendly: isLargePrintFriendly ?? this.isLargePrintFriendly,
      includePictureBoxes: includePictureBoxes ?? this.includePictureBoxes,
      instructions: instructions ?? this.instructions,
      sections: sections ?? this.sections,
      answerKey: answerKey ?? this.answerKey,
      teacherNotes: teacherNotes ?? this.teacherNotes,
      classId: classId ?? this.classId,
      isShared: isShared ?? this.isShared,
    );
  }
}
