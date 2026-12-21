import 'question.dart';

class Assessment {
  final String id;
  final String skillTitle;
  final String skillCategory;
  final List<Question> questions;

  const Assessment({
    required this.id,
    required this.skillTitle,
    required this.skillCategory,
    required this.questions,
  });

  int get totalQuestions => questions.length;
}

class UserBasicInfo {
  final String goal;
  final String dailyLearningTime;
  final String selfReportedExperience;

  const UserBasicInfo({
    required this.goal,
    required this.dailyLearningTime,
    required this.selfReportedExperience,
  });

  Map<String, dynamic> toMap() {
    return {
      'goal': goal,
      'dailyLearningTime': dailyLearningTime,
      'selfReportedExperience': selfReportedExperience,
    };
  }

  factory UserBasicInfo.fromMap(Map<String, dynamic> map) {
    return UserBasicInfo(
      goal: map['goal'] as String? ?? 'Learn from the beginning',
      dailyLearningTime: map['dailyLearningTime'] as String? ?? '1 hour',
      selfReportedExperience: map['selfReportedExperience'] as String? ?? 'Beginner',
    );
  }
}

class UserAnswer {
  final String questionId;
  final int selectedOptionIndex;
  final bool isCorrect;
  final QuestionDifficulty difficulty;
  final String topic;

  const UserAnswer({
    required this.questionId,
    required this.selectedOptionIndex,
    required this.isCorrect,
    required this.difficulty,
    required this.topic,
  });

  Map<String, dynamic> toMap() {
    return {
      'questionId': questionId,
      'selectedOptionIndex': selectedOptionIndex,
      'isCorrect': isCorrect,
      'difficulty': difficulty.name,
      'topic': topic,
    };
  }

  factory UserAnswer.fromMap(Map<String, dynamic> map) {
    return UserAnswer(
      questionId: map['questionId'] as String,
      selectedOptionIndex: map['selectedOptionIndex'] as int,
      isCorrect: map['isCorrect'] as bool,
      difficulty: QuestionDifficulty.values.firstWhere(
        (d) => d.name == map['difficulty'],
        orElse: () => QuestionDifficulty.easy,
      ),
      topic: map['topic'] as String,
    );
  }
}
