enum QuestionDifficulty {
  easy,
  medium,
  hard;

  int get pointWeight {
    switch (this) {
      case QuestionDifficulty.easy:
        return 1;
      case QuestionDifficulty.medium:
        return 2;
      case QuestionDifficulty.hard:
        return 3;
    }
  }

  String get displayName {
    switch (this) {
      case QuestionDifficulty.easy:
        return 'Easy';
      case QuestionDifficulty.medium:
        return 'Medium';
      case QuestionDifficulty.hard:
        return 'Hard';
    }
  }
}

class Question {
  final String id;
  final String question;
  final List<String> options;
  final int correctOptionIndex;
  final QuestionDifficulty difficulty;
  final String topic;
  final String explanation;
  final String? hint;

  const Question({
    required this.id,
    required this.question,
    required this.options,
    required this.correctOptionIndex,
    required this.difficulty,
    required this.topic,
    required this.explanation,
    this.hint,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'options': options,
      'correctOptionIndex': correctOptionIndex,
      'difficulty': difficulty.name,
      'topic': topic,
      'explanation': explanation,
      'hint': hint,
    };
  }

  factory Question.fromMap(Map<String, dynamic> map) {
    return Question(
      id: map['id'] as String,
      question: map['question'] as String,
      options: List<String>.from(map['options'] as List),
      correctOptionIndex: map['correctOptionIndex'] as int,
      difficulty: QuestionDifficulty.values.firstWhere(
        (d) => d.name == map['difficulty'],
        orElse: () => QuestionDifficulty.easy,
      ),
      topic: map['topic'] as String,
      explanation: map['explanation'] as String,
      hint: map['hint'] as String?,
    );
  }
}
