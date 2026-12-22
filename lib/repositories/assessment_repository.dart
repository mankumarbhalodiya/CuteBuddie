import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/assessment.dart';
import '../models/assessment_result.dart';
import '../models/question.dart';
import '../models/skill_data.dart';
import '../services/api_service.dart';

class AssessmentRepository {
  AssessmentRepository._internal();
  static final AssessmentRepository instance = AssessmentRepository._internal();
  static const String _prefsKeyPrefix = 'assessment_history_v1_';

  final List<AssessmentResult> _history = [];
  final ValueNotifier<List<AssessmentResult>> historyNotifier = ValueNotifier<List<AssessmentResult>>([]);
  final Map<String, Set<String>> _seenQuestionIdsBySkill = {};
  final Random _random = Random();
  int? _loadedUserId;

  List<AssessmentResult> get history => List.unmodifiable(_history);

  String _storageKey(int userId) => '$_prefsKeyPrefix$userId';

  Future<void> initFromLocal([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    if (_loadedUserId == uid && _history.isNotEmpty) return;
    _loadedUserId = uid;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(uid));
      _history.clear();
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List;
        for (final item in decoded) {
          if (item is Map) {
            _history.add(
              AssessmentResult.fromMap(Map<String, dynamic>.from(item)),
            );
          }
        }
      }
      historyNotifier.value = List.from(_history);
    } catch (e) {
      debugPrint('[AssessmentRepository] initFromLocal skipped: $e');
    }
  }

  Future<void> _persistLocal([int? userId]) async {
    final uid = userId ?? _loadedUserId ?? ApiService.instance.currentUserId;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(_history.map((r) => r.toMap()).toList());
      await prefs.setString(_storageKey(uid), encoded);
    } catch (e) {
      debugPrint('[AssessmentRepository] persistLocal skipped: $e');
    }
  }

  Future<void> syncFromBackend([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    await initFromLocal(uid);
    final rows = await ApiService.instance.fetchAssessmentResults(uid);
    if (rows == null || rows.isEmpty) return;

    bool added = false;
    for (final row in rows) {
      final title = ((row['skill_name'] as String?) ?? '').trim();
      if (title.isEmpty) continue;
      final earned = (row['score'] as num?)?.toInt() ?? 0;
      final total = (row['total_score'] as num?)?.toInt() ?? 0;
      final pct = double.tryParse(row['percentage']?.toString() ?? '') ?? 0.0;
      final levelStr = ((row['level'] as String?) ?? 'Beginner').toLowerCase();
      final level = SkillLevel.values.firstWhere(
        (l) => l.name == levelStr,
        orElse: () => SkillLevel.beginner,
      );
      final completedAt =
          DateTime.tryParse(row['completed_at']?.toString() ?? '') ??
              DateTime.now();
      final isDuplicate = _history.any((r) =>
          r.skillTitle.toLowerCase().trim() == title.toLowerCase() &&
          r.earnedPoints == earned &&
          r.totalPoints == total &&
          r.completedAt.difference(completedAt).inMinutes.abs() < 2);
      if (isDuplicate) continue;

      const zeroPerf = DifficultyPerformance(
        totalQuestions: 0,
        correctQuestions: 0,
        totalPoints: 0,
        earnedPoints: 0,
        percentage: 0,
      );
      Map<String, dynamic>? details;
      final rawDetails = row['details_json'];
      if (rawDetails is String && rawDetails.isNotEmpty) {
        try {
          details = Map<String, dynamic>.from(jsonDecode(rawDetails) as Map);
        } catch (_) {}
      } else if (rawDetails is Map) {
        details = Map<String, dynamic>.from(rawDetails);
      }

      if (details != null) {
        try {
          _history.add(
            AssessmentResult.fromMap({
              ...details,
              'id': 'remote_${row['id'] ?? completedAt.millisecondsSinceEpoch}',
              'skillTitle': title,
              'skillCategory': (row['category'] as String?) ?? (details['skillCategory'] as String?) ?? 'General',
              'completedAt': completedAt.toIso8601String(),
              'totalPoints': total,
              'earnedPoints': earned,
              'percentage': pct,
              'level': level.name,
            }),
          );
          added = true;
          continue;
        } catch (_) {}
      }

      _history.add(
        AssessmentResult(
          id: 'remote_${row['id'] ?? completedAt.millisecondsSinceEpoch}',
          skillTitle: title,
          skillCategory: (row['category'] as String?) ?? 'General',
          completedAt: completedAt,
          totalPoints: total,
          earnedPoints: earned,
          percentage: pct,
          level: level,
          easyPerformance: zeroPerf,
          mediumPerformance: zeroPerf,
          hardPerformance: zeroPerf,
          topicPerformances: const [],
          strongTopics: const [],
          moderateTopics: const [],
          weakTopics: const [],
          recommendedNextSteps: const [],
        ),
      );
      added = true;
    }

    if (added) {
      _history.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      historyNotifier.value = List.from(_history);
      await _persistLocal(uid);
    }
  }

  void saveResult(AssessmentResult result) {
    _history.insert(0, result);
    historyNotifier.value = List.from(_history);
    _persistLocal();
  }

  void clearHistory() {
    _history.clear();
    historyNotifier.value = [];
    _persistLocal();
  }

  void resetInMemory() {
    _history.clear();
    _loadedUserId = null;
    historyNotifier.value = [];
  }

  void removeResultsForSkill(String skillTitle) {
    final clean = skillTitle.toLowerCase().trim();
    _history.removeWhere((res) => res.skillTitle.toLowerCase().trim() == clean);
    historyNotifier.value = List.from(_history);
    _persistLocal();
  }

  AssessmentResult? getLatestResultForSkill(String skillTitle) {
    final clean = skillTitle.toLowerCase().trim();
    for (final res in _history) {
      if (res.skillTitle.toLowerCase().trim() == clean) {
        return res;
      }
    }
    return null;
  }

  bool _hasWholeWord(String text, List<String> words) {
    final pattern = words.map(RegExp.escape).join('|');
    return RegExp('\\b($pattern)\\b', caseSensitive: false).hasMatch(text);
  }

  Question _shuffleQuestionOptions(Question q) {
    if (q.options.length <= 1 ||
        q.correctOptionIndex < 0 ||
        q.correctOptionIndex >= q.options.length) {
      return q;
    }
    final indexed = List<MapEntry<int, String>>.generate(
      q.options.length,
      (i) => MapEntry(i, q.options[i]),
    )..shuffle(_random);
    final newCorrect = indexed.indexWhere((e) => e.key == q.correctOptionIndex);
    return Question(
      id: q.id,
      question: q.question,
      options: indexed.map((e) => e.value).toList(),
      correctOptionIndex: newCorrect >= 0 ? newCorrect : q.correctOptionIndex,
      difficulty: q.difficulty,
      topic: q.topic,
      explanation: q.explanation,
    );
  }

  /// Full 35-MCQ bank per subject (99 subjects × 35 = 3,465 MCQs).
  List<Question> getQuestionBankForSkill(String skillTitle, String skillCategory) {
    final lowerTitle = skillTitle.toLowerCase();

    List<Question> base20;
    if (_hasWholeWord(lowerTitle, ['python'])) {
      base20 = _pythonQuestions;
    } else if (_hasWholeWord(lowerTitle, ['flutter', 'dart'])) {
      base20 = _flutterQuestions;
    } else if (_hasWholeWord(lowerTitle, ['java']) &&
        !_hasWholeWord(lowerTitle, ['javascript'])) {
      base20 = _javaQuestions;
    } else if (lowerTitle.contains('ui/ux') ||
        _hasWholeWord(lowerTitle, ['ui', 'ux'])) {
      base20 = _uiUxQuestions;
    } else if (lowerTitle.contains('data science') ||
        lowerTitle.contains('data scientist') ||
        lowerTitle.contains('machine learning') ||
        lowerTitle.contains('data analytics') ||
        _hasWholeWord(lowerTitle, ['ai'])) {
      base20 = _dataScienceQuestions;
    } else {
      return _generateCuratedQuestions(skillTitle, skillCategory, easyCount: 15, mediumCount: 12, hardCount: 8);
    }

    final extra15 = _generateCuratedQuestions(
      skillTitle,
      skillCategory,
      easyCount: 5,
      mediumCount: 6,
      hardCount: 4,
      idOffset: 100,
    );
    return [...base20, ...extra15];
  }

  /// Retrieves a balanced skill-specific assessment (default 20 questions: 10 Easy, 6 Medium, 4 Hard; or 15 questions: 6 Easy, 5 Medium, 4 Hard).
  Assessment getAssessmentForSkill(
    String skillTitle,
    String skillCategory, {
    int questionCount = 20,
  }) {
    final bank = getQuestionBankForSkill(skillTitle, skillCategory);

    List<Question> selected;
    if (questionCount >= 35) {
      selected = bank;
    } else if (questionCount == 15) {
      selected = _pickNonRepeatingQuestions(
        skillTitle.toLowerCase().trim(),
        bank,
        easyCount: 6,
        mediumCount: 5,
        hardCount: 4,
      );
    } else {
      final easy = bank.where((q) => q.difficulty == QuestionDifficulty.easy).take(10);
      final med = bank.where((q) => q.difficulty == QuestionDifficulty.medium).take(6);
      final hard = bank.where((q) => q.difficulty == QuestionDifficulty.hard).take(4);
      selected = [...easy, ...med, ...hard];
    }

    return Assessment(
      id: 'asmt_${skillTitle.replaceAll(' ', '_').toLowerCase()}',
      skillTitle: skillTitle,
      skillCategory: skillCategory,
      questions: selected.map(_shuffleQuestionOptions).toList(),
    );
  }

  Assessment buildAssessmentFromBank({
    required String skillTitle,
    required String skillCategory,
    required List<Question> bank,
    int questionCount = 15,
  }) {
    final selected = questionCount >= 35
        ? bank
        : _pickNonRepeatingQuestions(
            skillTitle.toLowerCase().trim(),
            bank,
            easyCount: 6,
            mediumCount: 5,
            hardCount: 4,
          );

    return Assessment(
      id: 'asmt_${skillTitle.replaceAll(' ', '_').toLowerCase()}',
      skillTitle: skillTitle,
      skillCategory: skillCategory,
      questions: selected.map(_shuffleQuestionOptions).toList(),
    );
  }

  List<Question> _pickNonRepeatingQuestions(
    String skillKey,
    List<Question> bank, {
    required int easyCount,
    required int mediumCount,
    required int hardCount,
  }) {
    final seen = _seenQuestionIdsBySkill.putIfAbsent(skillKey, () => <String>{});

    List<Question> pickTier(QuestionDifficulty diff, int count) {
      final tier = bank.where((q) => q.difficulty == diff).toList();
      final unseen = tier.where((q) => !seen.contains(q.id)).toList()..shuffle(_random);

      if (unseen.length >= count) {
        final chosen = unseen.take(count).toList();
        seen.addAll(chosen.map((q) => q.id));
        return chosen;
      }

      // If fewer unseen remain than needed, take all unseen first, reset tier seen, and top up
      final chosen = <Question>[...unseen];
      for (final q in tier) {
        seen.remove(q.id);
      }
      final remainingPool = tier.where((q) => !chosen.any((c) => c.id == q.id)).toList()
        ..shuffle(_random);
      chosen.addAll(remainingPool.take(count - chosen.length));
      seen.addAll(chosen.map((q) => q.id));
      return chosen;
    }

    return [
      ...pickTier(QuestionDifficulty.easy, easyCount),
      ...pickTier(QuestionDifficulty.medium, mediumCount),
      ...pickTier(QuestionDifficulty.hard, hardCount),
    ];
  }

  // ==========================================
  // 1. PYTHON DEVELOPER (20 Questions: 10 Easy, 6 Medium, 4 Hard)
  // ==========================================
  static final List<Question> _pythonQuestions = [
    // 10 EASY (Topic: Syntax, Data Types, Functions)
    const Question(
      id: 'py_e1',
      question: 'Which of the following data types in Python is immutable?',
      options: ['List', 'Dictionary', 'Set', 'Tuple'],
      correctOptionIndex: 3,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Types',
      explanation: 'Tuples and strings are immutable in Python; lists, dictionaries, and sets are mutable.',
      hint: 'Think about which collection cannot be modified in place once created.',
    ),
    const Question(
      id: 'py_e2',
      question: 'How do you create a function in Python?',
      options: ['function myFunc():', 'def myFunc():', 'create myFunc():', 'func myFunc():'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Functions',
      explanation: 'Python uses the "def" keyword to define functions.',
    ),
    const Question(
      id: 'py_e3',
      question: 'What is the output of len(["a", "b", "c"])?',
      options: ['2', '3', '4', 'Error'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Structures',
      explanation: 'The len() function returns the number of items in a sequence.',
    ),
    const Question(
      id: 'py_e4',
      question: 'Which operator is used for integer floor division in Python?',
      options: ['/', '//', '%', '^'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Operators',
      explanation: '// performs floor division returning the nearest lower integer.',
    ),
    const Question(
      id: 'py_e5',
      question: 'How do you start a single-line comment in Python?',
      options: ['//', '/*', '#', '--'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Operators',
      explanation: '# is used for single-line comments in Python.',
    ),
    const Question(
      id: 'py_e6',
      question: 'What does the list.append(x) method do?',
      options: [
        'Adds x to the beginning of the list',
        'Adds x to the end of the list',
        'Replaces all elements with x',
        'Sorts the list with x'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Structures',
      explanation: 'append() places the given element at the end of the existing list.',
    ),
    const Question(
      id: 'py_e7',
      question: 'What is the boolean value of bool(0) and bool([]) in Python?',
      options: ['True and True', 'False and False', 'True and False', 'False and True'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Types',
      explanation: '0, empty sequences ([]), and None evaluate to False in boolean contexts.',
    ),
    const Question(
      id: 'py_e8',
      question: 'Which keyword is used to handle exceptions in Python alongside "try"?',
      options: ['catch', 'except', 'rescue', 'handle'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Error Handling',
      explanation: 'Python pairs "try" with "except" to catch and process exceptions.',
    ),
    const Question(
      id: 'py_e9',
      question: 'What will print(type({"name": "Alex"})) output?',
      options: ['<class "set">', '<class "dict">', '<class "object">', '<class "map">'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Types',
      explanation: 'Key-value pairs enclosed in curly braces denote a Python dictionary.',
    ),
    const Question(
      id: 'py_e10',
      question: 'Which built-in function returns an iterator of numbers from 0 up to n-1?',
      options: ['loop(n)', 'range(n)', 'sequence(n)', 'series(n)'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Control Flow',
      explanation: 'range(n) generates numbers from 0 up to n-1.',
    ),

    // 6 MEDIUM (Topic: OOP, List Comprehensions, File I/O, Generators)
    const Question(
      id: 'py_m1',
      question: 'What is the output of [x**2 for x in range(4) if x % 2 == 0]?',
      options: ['[0, 1, 4, 9]', '[0, 4]', '[4, 16]', '[1, 9]'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Data Structures',
      explanation: 'For range(4) [0, 1, 2, 3], even numbers are 0 and 2. 0^2 = 0, 2^2 = 4 -> [0, 4].',
    ),
    const Question(
      id: 'py_m2',
      question: 'In Python OOP, what is the role of "__init__"?',
      options: [
        'Destructor called when an object is deleted',
        'Constructor/initializer invoked during instance creation',
        'Static factory method',
        'Private module initializer'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'OOP',
      explanation: '__init__ is the initializer method automatically invoked when a class is instantiated.',
    ),
    const Question(
      id: 'py_m3',
      question: 'What keyword turns a standard function into a Generator function?',
      options: ['return', 'yield', 'async', 'generate'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Functions',
      explanation: 'The yield keyword pauses execution and returns a generator iterator value.',
    ),
    const Question(
      id: 'py_m4',
      question: 'What is the purpose of the "with open(\'file.txt\') as f:" context manager?',
      options: [
        'Reads the entire file asynchronously',
        'Guarantees automatic file closure even if exceptions occur',
        'Compresses the file on the fly',
        'Locks file access across all threads'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'File I/O',
      explanation: 'The "with" statement guarantees that __exit__ is called, closing the file descriptor safely.',
    ),
    const Question(
      id: 'py_m5',
      question: 'What does *args and **kwargs allow a function to accept?',
      options: [
        'Arbitrary positional arguments and arbitrary keyword arguments',
        'Pointers and reference addresses',
        'Mandatory type-checked arguments only',
        'Static class attributes'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.medium,
      topic: 'Functions',
      explanation: '*args captures variable positional arguments; **kwargs captures variable keyword arguments.',
    ),
    const Question(
      id: 'py_m6',
      question: 'In Python, what is the difference between "is" and "=="?',
      options: [
        '"==" checks object identity; "is" checks value equality',
        '"is" checks object identity (same memory address); "==" checks value equality',
        'There is no difference in modern Python',
        '"is" is only for string comparisons'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Syntax & Operators',
      explanation: '"is" verifies whether two references point to the same memory identity (id()), whereas "==" compares equivalence of values.',
    ),

    // 4 HARD (Topic: Concurrency, Metaclasses, GIL, Memory)
    const Question(
      id: 'py_h1',
      question: 'How does the Global Interpreter Lock (GIL) impact multi-threaded CPU-bound programs in CPython?',
      options: [
        'It speeds them up by multiplexing threads across hardware cores',
        'It restricts execution so only one thread executes Python bytecode at a time, limiting CPU parallelism',
        'It converts CPU threads automatically into GPU shaders',
        'It only affects I/O bound operations'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Concurrency & Architecture',
      explanation: 'The GIL prevents multi-threaded CPython from running native CPU threads in parallel across multiple CPU cores.',
    ),
    const Question(
      id: 'py_h2',
      question: 'What is a Python Decorator under the hood?',
      options: [
        'A compiled binary macro injected at runtime',
        'A higher-order function that takes another function as an argument and returns an altered function',
        'A syntactic wrapper specifically for class inheritance',
        'A specialized thread lock'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Advanced Architecture',
      explanation: 'Decorators are callable higher-order functions that accept a callable and return an enhanced callable.',
    ),
    const Question(
      id: 'py_h3',
      question: 'What happens when a default mutable argument is declared like "def fn(val, items=[])"?',
      options: [
        'A new list is created on every call',
        'The default list is instantiated once at function definition and shared across all subsequent invocations',
        'Python raises a SyntaxError at compile time',
        'The argument is converted into a frozen set'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Advanced Architecture',
      explanation: 'Default arguments are evaluated once at module definition time, causing mutable defaults to persist state across calls.',
    ),
    const Question(
      id: 'py_h4',
      question: 'What is the purpose of "__slots__" in a Python class?',
      options: [
        'Defines allowable method signatures for interfaces',
        'Prevents the dynamic creation of __dict__, significantly reducing memory usage per instance',
        'Configures thread slot pools for async loops',
        'Enforces static types on all attributes'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'OOP',
      explanation: '__slots__ reserves space for a fixed set of attributes, avoiding per-instance __dict__ allocation and saving memory.',
    ),
  ];

  // ==========================================
  // 2. FLUTTER DEVELOPER (20 Questions: 10 Easy, 6 Medium, 4 Hard)
  // ==========================================
  static final List<Question> _flutterQuestions = [
    // 10 EASY
    const Question(
      id: 'fl_e1',
      question: 'Which language is used to build apps in Flutter?',
      options: ['Kotlin', 'Swift', 'Dart', 'TypeScript'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Dart Fundamentals',
      explanation: 'Flutter applications are written in Google Dart.',
    ),
    const Question(
      id: 'fl_e2',
      question: 'What is the primary difference between StatelessWidget and StatefulWidget?',
      options: [
        'StatelessWidget can change its UI dynamically, StatefulWidget cannot',
        'StatefulWidget maintains mutable internal state over its lifecycle; StatelessWidget is immutable',
        'StatelessWidget requires an animation controller',
        'StatefulWidget cannot accept constructor parameters'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Widgets & UI',
      explanation: 'StatefulWidget holds a mutable State object that can trigger rebuilds via setState().',
    ),
    const Question(
      id: 'fl_e3',
      question: 'Which method must be called to notify the framework that internal state has changed?',
      options: ['refreshUI()', 'updateState()', 'setState()', 'rebuild()'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'State Management',
      explanation: 'setState() schedules a build() run on the State object.',
    ),
    const Question(
      id: 'fl_e4',
      question: 'Which widget is typically used as the root scaffold structure for Material design pages?',
      options: ['Scaffold', 'AppShell', 'Container', 'PageView'],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Widgets & UI',
      explanation: 'Scaffold provides app bars, snack bars, floating action buttons, and drawers.',
    ),
    const Question(
      id: 'fl_e5',
      question: 'Which layout widget aligns its children horizontally in a line?',
      options: ['Column', 'Row', 'Stack', 'Wrap'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Widgets & UI',
      explanation: 'Row lays out its child widgets horizontally along the main axis.',
    ),
    const Question(
      id: 'fl_e6',
      question: 'What file lists the project dependencies and asset declarations in Flutter?',
      options: ['config.json', 'pubspec.yaml', 'flutter.manifest', 'project.gradle'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Project Architecture',
      explanation: 'pubspec.yaml manages package dependencies, font families, and assets.',
    ),
    const Question(
      id: 'fl_e7',
      question: 'Which keyword in Dart denotes a variable that is initialized once at runtime and cannot be reassigned?',
      options: ['const', 'final', 'static', 'val'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Dart Fundamentals',
      explanation: 'final variables can only be set once at runtime; const variables are compile-time constants.',
    ),
    const Question(
      id: 'fl_e8',
      question: 'What is the purpose of Expanded in a Flex layout (Row/Column)?',
      options: [
        'Shrinks children to minimum possible size',
        'Expands a child to fill the remaining available space along the main axis',
        'Centers the child vertically',
        'Adds drop shadows to children'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Widgets & UI',
      explanation: 'Expanded consumes available extra flex space along the parent axis.',
    ),
    const Question(
      id: 'fl_e9',
      question: 'Which widget allows users to scroll through a large or lazy list of items efficiently?',
      options: ['Column', 'ListView.builder', 'SingleChildScrollView', 'Stack'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Widgets & UI',
      explanation: 'ListView.builder lazily instantiates only items currently visible on screen.',
    ),
    const Question(
      id: 'fl_e10',
      question: 'What does "Hot Reload" in Flutter do during development?',
      options: [
        'Recompiles the entire APK from scratch',
        'Injects updated source code into the running Dart VM without losing state',
        'Clears the app database cache',
        'Restarts the operating system kernel'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Project Architecture',
      explanation: 'Hot Reload injects changed code into the VM, preserving the existing app state.',
    ),

    // 6 MEDIUM
    const Question(
      id: 'fl_m1',
      question: 'What are the three trees that Flutter maintains under the hood?',
      options: [
        'Source Tree, Binary Tree, AST',
        'Widget Tree, Element Tree, RenderObject Tree',
        'Component Tree, DOM Tree, Style Tree',
        'UI Tree, Logical Tree, Platform Tree'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Rendering Pipeline',
      explanation: 'Flutter has Widget (configuration), Element (instantiation/lifecycle), and RenderObject (layout & painting) trees.',
    ),
    const Question(
      id: 'fl_m2',
      question: 'How do you perform an asynchronous HTTP request in Dart?',
      options: [
        'Using Future with async/await',
        'Using raw synchronous threads',
        'Using GCD blocks',
        'Using web workers'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.medium,
      topic: 'Async & Networking',
      explanation: 'Dart uses Futures along with async/await syntax to handle asynchronous operations cleanly.',
    ),
    const Question(
      id: 'fl_m3',
      question: 'What is the purpose of Keys in Flutter widgets?',
      options: [
        'Securing API endpoints in headers',
        'Preserving widget state when widgets change positions in the Element tree',
        'Indexing sqlite rows',
        'Registering custom routes'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Widgets & UI',
      explanation: 'Keys allow Flutter to identify which elements to reuse or match when collections of widgets reorder or modify.',
    ),
    const Question(
      id: 'fl_m4',
      question: 'Which method is called exactly once when a State object is inserted into the tree?',
      options: ['build()', 'initState()', 'didUpdateWidget()', 'activate()'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'State Management',
      explanation: 'initState() is called once when the State object is created and inserted into the tree.',
    ),
    const Question(
      id: 'fl_m5',
      question: 'In Flutter navigation, what does Navigator.pushReplacement() do?',
      options: [
        'Adds a modal on top of current route',
        'Replaces the current route with a new route, removing the previous one from the history stack',
        'Clears the entire navigation stack back to home',
        'Renders a bottom sheet'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Navigation & Routing',
      explanation: 'pushReplacement disposes the current route and pushes the new route in its place.',
    ),
    const Question(
      id: 'fl_m6',
      question: 'What is an InheritedWidget primarily used for?',
      options: [
        'Drawing custom vector paths with Canvas',
        'Efficiently propagating data down the widget tree without manual prop drilling',
        'Handling deep linking on iOS and Android',
        'Compiling Dart into C++'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'State Management',
      explanation: 'InheritedWidget provides the foundation for data propagation and state management solutions like Provider.',
    ),

    // 4 HARD
    const Question(
      id: 'fl_h1',
      question: 'How do Dart Isolates achieve concurrent execution without shared mutable memory races?',
      options: [
        'They share the same heap and use mutex locks',
        'Each isolate has its own isolated memory heap and event loop, communicating exclusively via message passing (Ports)',
        'They execute in parallel on the GPU core',
        'They use atomic compare-and-swap operations on global variables'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Concurrency & Performance',
      explanation: 'Dart Isolates do not share memory; they communicate by sending messages through SendPort/ReceivePort.',
    ),
    const Question(
      id: 'fl_h2',
      question: 'What is the Golden Rule of Flutter Layout regarding constraints and sizes?',
      options: [
        'Sizes go down. Constraints go up. Parents decide position.',
        'Constraints go down. Sizes go up. Parents set position.',
        'Widgets size themselves independently of parent constraints.',
        'RenderObjects dictate constraints to parents.'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Rendering Pipeline',
      explanation: 'The fundamental rule is: Constraints go down, Sizes go up, Parents set position.',
    ),
    const Question(
      id: 'fl_h3',
      question: 'What mechanism in Flutter allows native Kotlin/Swift code to communicate bi-directionally with Dart?',
      options: ['JNI direct pointers', 'Platform Channels (MethodChannel/EventChannel)', 'Shared socket pipes', 'WebSockets'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Project Architecture',
      explanation: 'Platform Channels serialize asynchronous messages between the Dart runtime and host OS platforms.',
    ),
    const Question(
      id: 'fl_h4',
      question: 'When optimizing widget rebuilds, what is the impact of using "const" constructors on widgets?',
      options: [
        'It forces the widget to compile into machine code ahead of time',
        'It creates a canonical instance in memory, allowing Flutter to short-circuit rebuilds when parent widgets update',
        'It disables user interaction for that widget branch',
        'It stores the widget in flash storage'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Concurrency & Performance',
      explanation: 'const widgets are instantiated once at compile time; the framework recognizes identical references and avoids rebuilding them.',
    ),
  ];

  // ==========================================
  // 3. JAVA DEVELOPER (20 Questions: 10 Easy, 6 Medium, 4 Hard)
  // ==========================================
  static final List<Question> _javaQuestions = [
    // 10 EASY
    const Question(
      id: 'jv_e1',
      question: 'Which principle of OOP describes restricting direct access to object state via private fields and getters/setters?',
      options: ['Inheritance', 'Encapsulation', 'Polymorphism', 'Abstraction'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'OOP Fundamentals',
      explanation: 'Encapsulation bundles data with methods and restricts direct access to internal components.',
    ),
    const Question(
      id: 'jv_e2',
      question: 'What is the entry point method signature for any standard Java standalone application?',
      options: [
        'public void main(String args)',
        'public static void main(String[] args)',
        'static void start()',
        'public void run()'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Core',
      explanation: 'The standard entry point is: public static void main(String[] args).',
    ),
    const Question(
      id: 'jv_e3',
      question: 'Which collection implementation in java.util does NOT allow duplicate elements?',
      options: ['ArrayList', 'LinkedList', 'HashSet', 'Vector'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Collections',
      explanation: 'Set implementations such as HashSet guarantee element uniqueness.',
    ),
    const Question(
      id: 'jv_e4',
      question: 'Which keyword prevents a class from being subclassed in Java?',
      options: ['static', 'final', 'sealed', 'const'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Core',
      explanation: 'Declaring a class as "final" prevents inheritance.',
    ),
    const Question(
      id: 'jv_e5',
      question: 'What is the default value of a boolean primitive field in a Java class?',
      options: ['true', 'false', 'null', '0'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Core',
      explanation: 'Instance boolean fields default to false.',
    ),
    const Question(
      id: 'jv_e6',
      question: 'What does JVM stand for?',
      options: ['Java Variable Manager', 'Java Virtual Machine', 'Java Verification Module', 'Java Visual Mode'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'JVM Architecture',
      explanation: 'JVM stands for Java Virtual Machine, which executes compiled bytecode.',
    ),
    const Question(
      id: 'jv_e7',
      question: 'Which exception is thrown when attempting to call a method on an object reference that is null?',
      options: ['NullPointerException', 'IllegalArgumentException', 'ClassCastException', 'IllegalStateException'],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Exception Handling',
      explanation: 'Invoking methods or fields on a null reference triggers NullPointerException.',
    ),
    const Question(
      id: 'jv_e8',
      question: 'How do strings behave in Java regarding mutability?',
      options: [
        'Strings are mutable and can be modified in place',
        'String objects are immutable; methods like toUpperCase() return new String instances',
        'Strings are only immutable if declared final',
        'Strings cannot be concatenated'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Syntax & Core',
      explanation: 'Strings in Java are immutable; any alteration produces a new string instance.',
    ),
    const Question(
      id: 'jv_e9',
      question: 'Which interface in java.util represents key-value mapping?',
      options: ['List', 'Collection', 'Map', 'Iterable'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Collections',
      explanation: 'Map represents an object that maps unique keys to values.',
    ),
    const Question(
      id: 'jv_e10',
      question: 'Which keyword is used to inherit from a parent class in Java?',
      options: ['implements', 'extends', 'inherits', 'super'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'OOP Fundamentals',
      explanation: '"extends" is used to inherit a class; "implements" is for interfaces.',
    ),

    // 6 MEDIUM
    const Question(
      id: 'jv_m1',
      question: 'What is the contract between equals() and hashCode() in Java?',
      options: [
        'If two objects have the same hashCode, they must be equal via equals()',
        'If two objects are equal according to equals(), they must produce the exact same hashCode()',
        'There is no required relationship',
        'hashCode() is only used for sorting'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Core Design Patterns',
      explanation: 'The Java contract mandates that if a.equals(b) is true, then a.hashCode() == b.hashCode() must be true.',
    ),
    const Question(
      id: 'jv_m2',
      question: 'What is the difference between Checked and Unchecked exceptions in Java?',
      options: [
        'Checked exceptions inherit from RuntimeException; Unchecked do not',
        'Checked exceptions must be explicitly declared or caught at compile-time; Unchecked (RuntimeExceptions) do not',
        'Unchecked exceptions stop the JVM immediately',
        'Checked exceptions cannot carry stack traces'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Exception Handling',
      explanation: 'Checked exceptions are checked at compile time and require handling via try-catch or throws.',
    ),
    const Question(
      id: 'jv_m3',
      question: 'In Spring Boot, which annotation marks a class as a REST controller providing JSON endpoints?',
      options: ['@Controller', '@RestController', '@Endpoint', '@Service'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Spring Framework',
      explanation: '@RestController combines @Controller and @ResponseBody, automatically serializing returns to JSON.',
    ),
    const Question(
      id: 'jv_m4',
      question: 'What does the "volatile" keyword guarantee when applied to a variable in Java?',
      options: [
        'Atomic compound operations like incrementing (i++)',
        'Visibility of writes across threads by reading/writing directly to main memory rather than thread CPU caches',
        'Prevents garbage collection of the variable',
        'Restricts variable access to a single thread'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Concurrency',
      explanation: 'volatile ensures visibility and prevents instruction reordering across thread caches, though it does not ensure mutual exclusion.',
    ),
    const Question(
      id: 'jv_m5',
      question: 'Which method on the Java Stream API transforms elements of a stream into another form?',
      options: ['filter()', 'map()', 'collect()', 'forEach()'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Collections',
      explanation: 'map() applies a mapper function to each element to produce a transformed stream.',
    ),
    const Question(
      id: 'jv_m6',
      question: 'What happens during Dependency Injection (DI) in Spring?',
      options: [
        'Objects construct their own dependencies manually using new keyword',
        'The Spring IoC container injects required dependencies into managed beans at startup',
        'Dependencies are compiled into byte binaries',
        'Database connections are converted to REST endpoints'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Spring Framework',
      explanation: 'Dependency Injection shifts object instantiation to the container, decoupling components.',
    ),

    // 4 HARD
    const Question(
      id: 'jv_h1',
      question: 'How does the G1 Garbage Collector in modern JVMs organize the Java heap?',
      options: [
        'As one single contiguous block of memory with no generations',
        'Into multiple equal-sized regions dynamically assigned Eden, Survivor, or Old generation roles',
        'Exclusively on off-heap native memory',
        'Using strict reference-counting pointers'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'JVM Architecture',
      explanation: 'G1 partitions the heap into equal-sized regional blocks and tracks garbage density per region.',
    ),
    const Question(
      id: 'jv_h2',
      question: 'What issue does the ForkJoinPool in Java Concurrency solve with work-stealing?',
      options: [
        'Prevents deadlocks in synchronized blocks',
        'Idle worker threads steal tasks from the deques of busy threads, optimizing multicore throughput',
        'Encrypts inter-thread communication',
        'Directly maps threads to hardware interrupts'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Concurrency',
      explanation: 'Work-stealing allows idle threads to steal pending subtasks from busy worker deques, preventing starvation.',
    ),
    const Question(
      id: 'jv_h3',
      question: 'What is the purpose of Spring Transactional propagation "REQUIRES_NEW"?',
      options: [
        'Joins the existing physical transaction if available',
        'Suspends the current transaction and begins a brand new independent transaction',
        'Executes non-transactionally without rollback capability',
        'Requires all tables to be recreated'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Spring Framework',
      explanation: 'PROPAGATION_REQUIRES_NEW suspends any surrounding transaction and commits/rolls back in isolation.',
    ),
    const Question(
      id: 'jv_h4',
      question: 'What happens during JVM Bytecode JIT (Just-In-Time) compilation and Tiered Compilation?',
      options: [
        'Java source is compiled into class files during git commit',
        'Hot code paths identified by profiling are compiled from bytecode into optimized native machine instructions at runtime',
        'Memory addresses are converted to ASCII strings',
        'Exceptions are automatically deleted from binaries'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'JVM Architecture',
      explanation: 'JIT compilers (C1 and C2) profile execution and compile frequently executed bytecode into native hardware instructions.',
    ),
  ];

  // ==========================================
  // 4. UI/UX DESIGNER (20 Questions: 10 Easy, 6 Medium, 4 Hard)
  // ==========================================
  static final List<Question> _uiUxQuestions = [
    // 10 EASY
    const Question(
      id: 'ux_e1',
      question: 'What is the primary difference between UI and UX design?',
      options: [
        'UI is how it looks and interfaces visually; UX is how the entire journey and experience functions and feels',
        'UI is only for mobile apps; UX is only for desktop websites',
        'UI handles coding; UX handles marketing',
        'There is no difference'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Design Principles',
      explanation: 'User Interface (UI) focuses on visual aesthetics, whereas User Experience (UX) focuses on user flow, usability, and architecture.',
    ),
    const Question(
      id: 'ux_e2',
      question: 'What does a Wireframe typically focus on?',
      options: [
        'Polished color palettes and shadows',
        'Structural layout, content hierarchy, and interface functional flow',
        'Marketing copywriting and SEO tags',
        'Final micro-animations'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Wireframing & Prototyping',
      explanation: 'Wireframes are low-fidelity blueprints establishing layout and information structure.',
    ),
    const Question(
      id: 'ux_e3',
      question: 'What is the 60-30-10 rule in color theory for UI design?',
      options: [
        '60% accent color, 30% secondary, 10% dominant background',
        '60% dominant background, 30% secondary surface color, 10% accent color for CTAs',
        '60% opacity for dark mode, 30% for light mode, 10% for blur',
        '60px padding, 30px margin, 10px radius'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Typography & Color',
      explanation: 'The 60-30-10 rule creates visual balance: 60% dominant, 30% secondary, 10% high-contrast accent.',
    ),
    const Question(
      id: 'ux_e4',
      question: 'What is an "Affordance" in interface design?',
      options: [
        'The cost of developing an interface component',
        'Visual properties of an element that suggest how it can be interacted with (e.g. a 3D button invites tapping)',
        'The server response time of an API',
        'Contrast ratio of text'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Design Principles',
      explanation: 'Affordances are cues that communicate the functionality and interaction possibilities of an element.',
    ),
    const Question(
      id: 'ux_e5',
      question: 'Which font style generally lacks small projecting strokes at the ends of characters and is preferred for modern digital screens?',
      options: ['Serif', 'Sans-Serif', 'Script', 'Monospace'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Typography & Color',
      explanation: 'Sans-serif typefaces (like Inter, Roboto) offer clean readability on digital screens.',
    ),
    const Question(
      id: 'ux_e6',
      question: 'What is the purpose of conducting a User Persona study?',
      options: [
        'To write copyright legal disclaimers',
        'To create realistic archetypes representing target user behaviors, motivations, and pain points',
        'To design company business cards',
        'To test database latency'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'User Research',
      explanation: 'Personas ground design decisions in user needs and real target demographic context.',
    ),
    const Question(
      id: 'ux_e7',
      question: 'What does WCAG stand for in accessible design?',
      options: [
        'Web Content Accessibility Guidelines',
        'Worldwide Consumer Application Group',
        'Widget Color Alignment Guide',
        'Web Component Architecture Graphics'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Accessibility',
      explanation: 'WCAG provides international standards for making digital web and app content accessible.',
    ),
    const Question(
      id: 'ux_e8',
      question: 'What is the recommended minimum touch target size on mobile screens according to Apple and Google?',
      options: ['16x16 dp', '24x24 dp', '48x48 dp / pt', '100x100 dp'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Design Principles',
      explanation: 'Google recommends at least 48x48 dp and Apple recommends 44x44 pt to avoid accidental mis-taps.',
    ),
    const Question(
      id: 'ux_e9',
      question: 'What is White Space (Negative Space) used for in layout design?',
      options: [
        'Filling empty gaps with decorative icons',
        'Providing breathing room, enhancing readability, and focusing attention on primary content',
        'Reducing screen brightness only',
        'Saving battery on OLED screens'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Design Principles',
      explanation: 'Negative space creates hierarchy, reduces cognitive fatigue, and directs focus.',
    ),
    const Question(
      id: 'ux_e10',
      question: 'What is an A/B test in product design?',
      options: [
        'Testing two versions of a design against each other with real users to measure conversion or engagement differences',
        'Testing design on Apple vs Blackberry',
        'Testing color mode A vs color mode B manually',
        'A formal grammar check'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Usability Testing',
      explanation: 'A/B testing splits traffic between variants to statistically determine which design yields better outcomes.',
    ),

    // 6 MEDIUM
    const Question(
      id: 'ux_m1',
      question: 'What does Fitts\'s Law state regarding user interaction and target acquisition?',
      options: [
        'Users scan pages in an F-shaped reading pattern',
        'The time to reach a target is a function of the distance to the target and the target\'s width/size',
        'Cognitive load increases quadratically with every option',
        'Simpler fonts are read faster'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Usability Testing',
      explanation: 'Fitts\'s Law demonstrates that larger targets closer to the user\'s pointer/thumb are much faster and easier to tap.',
    ),
    const Question(
      id: 'ux_m2',
      question: 'What does Hick\'s Law predict about decision time?',
      options: [
        'Users will always pick the first option',
        'The time it takes to make a decision increases with the number and complexity of choices presented',
        'Users prefer 3-column layouts',
        'Dark mode improves reading comprehension'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Design Principles',
      explanation: 'Hick\'s Law states that decision time logarithmically increases with more choices, emphasizing simplified UI.',
    ),
    const Question(
      id: 'ux_m3',
      question: 'In a Design System, what are "Design Tokens"?',
      options: [
        'Cryptocurrency used to license templates',
        'Platform-agnostic key-value pairs representing design decisions (e.g. colors, spacing, typography scales)',
        'Icons used for profile avatars',
        'Vector shapes in SVG'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Design Systems',
      explanation: 'Design tokens are atomic visual values (hex codes, pixel sizes) synced between Figma and codebases.',
    ),
    const Question(
      id: 'ux_m4',
      question: 'What is a "Card Sorting" exercise used for in Information Architecture?',
      options: [
        'Organizing marketing credit cards',
        'Discovering how target users categorize information and navigation concepts naturally in their minds',
        'Shuffling visual layout options randomly',
        'Testing smartphone touch sensitivity'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'User Research',
      explanation: 'Card sorting helps architects design intuitive navigation structures aligned with users\' mental models.',
    ),
    const Question(
      id: 'ux_m5',
      question: 'What is the minimum WCAG AA contrast ratio requirement for standard body text against its background?',
      options: ['2.5:1', '3.0:1', '4.5:1', '7.0:1'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.medium,
      topic: 'Accessibility',
      explanation: 'WCAG AA requires at least 4.5:1 for regular text and 3:1 for large text (18pt+ or bold 14pt+).',
    ),
    const Question(
      id: 'ux_m6',
      question: 'What is the purpose of Jakob\'s Law of Internet User Experience?',
      options: [
        'Users spend most of their time on other apps, so they expect your app to work like the ones they already know',
        'Websites must load within 1 second',
        'Every page must have a sticky header',
        'Users never scroll past the fold'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.medium,
      topic: 'Design Principles',
      explanation: 'Jakob\'s Law reminds designers to leverage familiar mental conventions rather than reinventing standard interactions.',
    ),

    // 4 HARD
    const Question(
      id: 'ux_h1',
      question: 'How do you effectively measure and reduce "Cognitive Load" (Intrinsic, Germane, Extraneous) in complex dashboards?',
      options: [
        'Add more animations and badges to guide users',
        'Minimize extraneous load through progressive disclosure and chunking, while preserving germane schema building',
        'Display all raw data tables upfront simultaneously',
        'Remove all text labels and replace them with abstract icons'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Cognitive Architecture',
      explanation: 'Progressive disclosure hides non-essential data until requested, reducing extraneous cognitive load.',
    ),
    const Question(
      id: 'ux_h2',
      question: 'In usability metrics, what differentiates the System Usability Scale (SUS) from the Single Ease Question (SEQ)?',
      options: [
        'SUS measures task-level difficulty immediately post-task; SEQ measures overall system usability at the end',
        'SUS is a 10-item questionnaire measuring overall perceived system usability; SEQ is a 1-item question rated right after a task',
        'SUS is only for hardware; SEQ is for software',
        'SUS measures page load times in milliseconds'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Usability Testing',
      explanation: 'SUS evaluates the holistic system experience via 10 questions, whereas SEQ gauges difficulty per individual task.',
    ),
    const Question(
      id: 'ux_h3',
      question: 'What is the primary risk of "Dark UX Patterns" (such as Confirmshaming or Roach Motels) in product design?',
      options: [
        'They make screen rendering darker than usual',
        'They destroy long-term brand trust, increase customer churn, and violate emerging consumer protection regulations',
        'They increase server storage requirements',
        'They cannot be rendered in modern browsers'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Design Ethics',
      explanation: 'Deceptive dark patterns cause user resentment, churn, and legal penalties under regulations like GDPR and FTC rules.',
    ),
    const Question(
      id: 'ux_h4',
      question: 'How does atomic design methodology structure UI design libraries?',
      options: [
        'Chronologically by release dates',
        'From Atoms (color/buttons) -> Molecules -> Organisms -> Templates -> Pages',
        'By backend database tables',
        'By operating system targets'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Design Systems',
      explanation: 'Brad Frost\'s Atomic Design builds scalable design hierarchies from foundational Atoms up to full Pages.',
    ),
  ];

  // ==========================================
  // 5. DATA SCIENTIST (20 Questions: 10 Easy, 6 Medium, 4 Hard)
  // ==========================================
  static final List<Question> _dataScienceQuestions = [
    // 10 EASY
    const Question(
      id: 'ds_e1',
      question: 'Which Python library is the industry standard for dataframe manipulation and tabular data analysis?',
      options: ['Flask', 'Pandas', 'PyTorch', 'BeautifulSoup'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Manipulation',
      explanation: 'Pandas provides high-performance data structures (DataFrames and Series).',
    ),
    const Question(
      id: 'ds_e2',
      question: 'What is the Median of a dataset?',
      options: [
        'The arithmetic average of all numbers',
        'The middle value that separates the higher half from the lower half of sorted data',
        'The most frequently occurring number',
        'The difference between maximum and minimum'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Statistics & Math',
      explanation: 'Median is the 50th percentile value in ordered data, resistant to outliers.',
    ),
    const Question(
      id: 'ds_e3',
      question: 'What type of machine learning task is predicting house prices from features like size and location?',
      options: ['Classification', 'Regression', 'Clustering', 'Reinforcement Learning'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Machine Learning',
      explanation: 'Predicting continuous numeric quantities is a regression task.',
    ),
    const Question(
      id: 'ds_e4',
      question: 'Which metric measures the spread or dispersion of data points around their mean?',
      options: ['Standard Deviation', 'Mode', 'Accuracy', 'Median'],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Statistics & Math',
      explanation: 'Standard deviation quantifies the amount of dispersion of values in a dataset.',
    ),
    const Question(
      id: 'ds_e5',
      question: 'What is an Outlier in a dataset?',
      options: [
        'A missing value denoted as NaN',
        'A data point that differs significantly from other observations in the distribution',
        'A duplicate row in a table',
        'The target label column'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Manipulation',
      explanation: 'Outliers are observations that lie an abnormal distance from other values.',
    ),
    const Question(
      id: 'ds_e6',
      question: 'Which chart is best suited to display the distribution and quartile summary of a numerical variable?',
      options: ['Pie Chart', 'Box Plot', 'Scatter Plot', 'Donut Chart'],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Visualization',
      explanation: 'Box plots display median, interquartile range (IQR), and potential outliers.',
    ),
    const Question(
      id: 'ds_e7',
      question: 'What does "Overfitting" mean in machine learning models?',
      options: [
        'The model performs well on training data but fails to generalize to unseen test data',
        'The model is too simple and performs poorly on both train and test data',
        'The model trains faster than expected',
        'The dataset is too small to load'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Model Evaluation',
      explanation: 'Overfitting occurs when a model learns noise and specific details of the training set rather than the underlying pattern.',
    ),
    const Question(
      id: 'ds_e8',
      question: 'What is the purpose of train_test_split before training a machine learning model?',
      options: [
        'To clean string columns',
        'To hold out an independent dataset to unbiasedly evaluate model generalization',
        'To compress disk storage',
        'To remove all missing values'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.easy,
      topic: 'Model Evaluation',
      explanation: 'Splitting data ensures we test the model on observations it has never seen during training.',
    ),
    const Question(
      id: 'ds_e9',
      question: 'Which of the following is an Unsupervised Learning algorithm?',
      options: ['Linear Regression', 'Logistic Regression', 'K-Means Clustering', 'Random Forest Classifier'],
      correctOptionIndex: 2,
      difficulty: QuestionDifficulty.easy,
      topic: 'Machine Learning',
      explanation: 'K-Means clusters unlabeled data points based on geometric proximity.',
    ),
    const Question(
      id: 'ds_e10',
      question: 'In NumPy, what is an ndarray?',
      options: [
        'A homogeneous n-dimensional array providing fast vectorized numerical operations',
        'A relational database table',
        'A dynamic web socket',
        'A JSON parser'
      ],
      correctOptionIndex: 0,
      difficulty: QuestionDifficulty.easy,
      topic: 'Data Manipulation',
      explanation: 'NumPy\'s ndarray stores homogeneous elements contiguously in memory for vectorized computations.',
    ),

    // 6 MEDIUM
    const Question(
      id: 'ds_m1',
      question: 'What problem does the Bias-Variance tradeoff describe?',
      options: [
        'Balancing CPU cores with memory during model training',
        'Underfitting due to excessive bias versus overfitting due to excessive model variance/sensitivity',
        'Trading data volume for algorithm complexity',
        'Choosing between SQL and NoSQL'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Model Evaluation',
      explanation: 'High bias causes underfitting; high variance causes overfitting. Optimal models minimize the sum of both errors.',
    ),
    const Question(
      id: 'ds_m2',
      question: 'Why is Accuracy often a misleading metric for highly imbalanced classification datasets (e.g. 99% negative cases)?',
      options: [
        'Accuracy cannot be calculated with floats',
        'A naive model predicting only the majority class achieves 99% accuracy while catching 0% of minority positive cases',
        'Accuracy is only for regression problems',
        'Scikit-learn does not support accuracy on imbalanced data'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Model Evaluation',
      explanation: 'When classes are heavily skewed, Precision, Recall, and PR-AUC are far more informative than raw accuracy.',
    ),
    const Question(
      id: 'ds_m3',
      question: 'What is the purpose of One-Hot Encoding categorical features?',
      options: [
        'Converting continuous numbers into integers',
        'Transforming categorical categories into binary dummy columns without introducing artificial ordinal relationships',
        'Normalizing feature variance to 1.0',
        'Reducing dimensionality with PCA'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Data Manipulation',
      explanation: 'One-hot encoding creates binary indicators for categories, preventing algorithms from assuming mathematical order.',
    ),
    const Question(
      id: 'ds_m4',
      question: 'What does the ROC-AUC score measure?',
      options: [
        'The exact training loss after 100 epochs',
        'The model\'s capability to discriminate between positive and negative classes across all possible decision thresholds',
        'The speed of gradient descent convergence',
        'The correlation coefficient between features'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Model Evaluation',
      explanation: 'ROC-AUC evaluates ranking ability across classification thresholds; 0.5 is random guessing and 1.0 is perfect discrimination.',
    ),
    const Question(
      id: 'ds_m5',
      question: 'What is the difference between L1 (Lasso) and L2 (Ridge) Regularization?',
      options: [
        'L1 adds squared penalty; L2 adds absolute value penalty',
        'L1 adds absolute value penalty leading to sparse feature coefficients (feature selection); L2 shrinks weights smoothly toward zero',
        'L1 is for neural networks; L2 is for linear models only',
        'L1 prevents underfitting; L2 prevents testing errors'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Machine Learning',
      explanation: 'Lasso (L1) penalizes absolute values and drives non-informative weights strictly to zero.',
    ),
    const Question(
      id: 'ds_m6',
      question: 'What does Principal Component Analysis (PCA) achieve?',
      options: [
        'Generates synthetic minority oversampling samples',
        'Reduces dataset dimensionality by projecting data onto orthogonal eigenvectors capturing maximal variance',
        'Imputes missing values with column means',
        'Computes p-values for hypothesis testing'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.medium,
      topic: 'Machine Learning',
      explanation: 'PCA identifies orthogonal principal directions of maximal variance to compress high-dimensional feature spaces.',
    ),

    // 4 HARD
    const Question(
      id: 'ds_h1',
      question: 'What mathematical issue occurs when multi-collinearity exists among features in an Ordinary Least Squares (OLS) linear model?',
      options: [
        'The gradient explodes immediately',
        'The matrix (X^T X) becomes nearly singular, causing unstable, inflated variance in coefficient estimates and misleading p-values',
        'The model is mathematically converted into a decision tree',
        'All predictions become zero'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Statistics & Math',
      explanation: 'High collinearity makes the design matrix nearly non-invertible, blowing up coefficient standard errors.',
    ),
    const Question(
      id: 'ds_h2',
      question: 'In Gradient Boosting (XGBoost/LightGBM), what is each successive decision tree trained to predict?',
      options: [
        'A randomly sampled subset of original raw target labels',
        'The negative gradients (pseudo-residuals) of the loss function with respect to the current ensemble predictions',
        'The probability distribution of input features',
        'The principal components of the training matrix'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Advanced Algorithms',
      explanation: 'Gradient boosting fits subsequent trees to the negative gradients (residuals) of the loss function to incrementally correct errors.',
    ),
    const Question(
      id: 'ds_h3',
      question: 'How does Cross-Entropy Loss mathematically penalize confident wrong predictions in multi-class classification?',
      options: [
        'Linearly based on Euclidean distance',
        'Logarithmically: as the predicted probability for the true class approaches 0, loss approaches infinity',
        'By capping the loss at 1.0',
        'It ignores incorrect probabilities'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Deep Learning & Math',
      explanation: 'Cross-entropy is -log(p_true); when p_true -> 0, -log(p) spikes asymptotically toward infinity.',
    ),
    const Question(
      id: 'ds_h4',
      question: 'What does SHAP (SHapley Additive exPlanations) compute for model interpretability based on cooperative game theory?',
      options: [
        'The optimal learning rate for Adam optimizer',
        'The fair marginal contribution of each feature to the difference between the actual prediction and baseline expectation',
        'The exact hardware power consumption per inference',
        'The correlation matrix between hidden layers'
      ],
      correctOptionIndex: 1,
      difficulty: QuestionDifficulty.hard,
      topic: 'Model Evaluation',
      explanation: 'SHAP calculates Shapley values from game theory to quantify the exact contribution of each feature to an individual prediction.',
    ),
  ];

  static List<String> _topicsFor(String skillTitle) {
    for (final cat in SkillRepository.categories) {
      for (final s in cat.skills) {
        if (s.title.toLowerCase() == skillTitle.toLowerCase()) {
          return [s.basicsTopics, s.coreTopics, s.advancedTopics];
        }
      }
    }
    return ['Core Fundamentals', 'Applied Practice', 'Advanced Mastery'];
  }

  static List<String> _splitSubtopics(String raw, String fallback) {
    final parts = raw
        .split('·')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
    return parts.isEmpty ? [fallback] : parts;
  }

  /// Subject-aware question generator supporting 35 distinct MCQs (15 Easy, 12 Medium, 8 Hard).
  static List<Question> _generateCuratedQuestions(
    String skillTitle,
    String category, {
    int easyCount = 10,
    int mediumCount = 6,
    int hardCount = 4,
    int idOffset = 0,
  }) {
    final List<Question> list = [];
    final topics = _topicsFor(skillTitle);
    final basicsList = _splitSubtopics(topics[0], 'Fundamentals');
    final coreList = _splitSubtopics(topics[1], 'Core Concepts');
    final advList = _splitSubtopics(topics[2], 'Advanced Mastery');
    final slug = skillTitle.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

    const easyTemplates = [
      'In {skill}, why is "{sub}" taught at the beginner stage?',
      'Which statement accurately describes "{sub}" in {skill}?',
      'When starting {skill}, what does "{sub}" help you do first?',
      'Which habit shows a solid grasp of "{sub}" in {skill}?',
      'In {cat}, how does "{sub}" support learning {skill}?',
      'What is the main purpose of practicing "{sub}" early in {skill}?',
      'Which beginner mistake is avoided by learning "{sub}" in {skill}?',
      'How does "{sub}" connect to everyday tasks in {skill}?',
      'When reviewing "{sub}" in {skill}, what should you check first?',
      'Which outcome shows you understand the basics of "{sub}" in {skill}?',
      'Why do {skill} roadmaps introduce "{sub}" before advanced topics?',
      'What makes "{sub}" an essential building block in {skill}?',
      'When applying "{sub}" in a simple {skill} exercise, what matters most?',
      'Which description best fits "{sub}" as a core {skill} foundation?',
      'How can a beginner steadily improve at "{sub}" in {skill}?',
    ];

    const mediumTemplates = [
      'When solving intermediate {skill} tasks with "{sub}", which practice works best?',
      'How do you avoid common mistakes while applying "{sub}" in {skill}?',
      'In a real {skill} scenario involving "{sub}", what should you prioritize?',
      'Which approach makes "{sub}" easier to reason about in {skill}?',
      'When debugging or reviewing "{sub}" in {skill}, what helps most?',
      'How should you structure "{sub}" when {skill} tasks grow in size?',
      'Which sign indicates strong intermediate skill with "{sub}" in {skill}?',
      'When combining "{sub}" with other {skill} concepts, what is best?',
      'In {cat}, what improves accuracy when working with "{sub}" in {skill}?',
      'Which workflow keeps "{sub}" reliable during medium {skill} challenges?',
      'What should you verify before finalizing a {skill} solution using "{sub}"?',
      'How do you choose the right technique for "{sub}" in {skill}?',
    ];

    const hardTemplates = [
      'At an advanced level in {skill}, what is key to mastering "{sub}"?',
      'Under complex constraints in {skill}, how should you handle "{sub}"?',
      'Which strategy best prevents subtle errors when using "{sub}" in {skill}?',
      'What distinguishes expert-level "{sub}" in {skill} ({cat})?',
      'When optimizing "{sub}" in high-stakes {skill} work, what comes first?',
      'How do experienced practitioners trade off complexity in "{sub}" for {skill}?',
      'Which principle guides architecture and edge-case handling for "{sub}" in {skill}?',
      'When standard patterns fail for "{sub}" in {skill}, what is the best next step?',
    ];

    for (int i = 1; i <= easyCount; i++) {
      final n = i + idOffset;
      final sub = basicsList[(i - 1) % basicsList.length];
      final stem = easyTemplates[(i - 1) % easyTemplates.length]
          .replaceAll('{skill}', skillTitle)
          .replaceAll('{sub}', sub)
          .replaceAll('{cat}', category);
      final correctIdx = i % 4;
      final distractors = [
        'It skips foundational rules to jump straight to advanced topics',
        'It is only used when ignoring structure and accuracy',
        'It replaces all other concepts in $category',
      ];
      final correctText =
          'It builds clear, reliable fundamentals around $sub in $skillTitle';
      final options = List<String>.from(distractors)..insert(correctIdx, correctText);

      list.add(
        Question(
          id: '${slug}_e$n',
          question: stem,
          options: options,
          correctOptionIndex: correctIdx,
          difficulty: QuestionDifficulty.easy,
          topic: sub,
          explanation: 'Understanding $sub gives you a dependable foundation for $skillTitle.',
        ),
      );
    }

    for (int i = 1; i <= mediumCount; i++) {
      final n = i + idOffset;
      final sub = coreList[(i - 1) % coreList.length];
      final stem = mediumTemplates[(i - 1) % mediumTemplates.length]
          .replaceAll('{skill}', skillTitle)
          .replaceAll('{sub}', sub)
          .replaceAll('{cat}', category);
      final correctIdx = (i + 1) % 4;
      final distractors = [
        'Guessing outputs without checking intermediate steps',
        'Avoiding practice problems and relying only on memorization',
        'Mixing unrelated assumptions without verifying logic',
      ];
      final correctText =
          'Breaking the task into clear steps and verifying $sub';
      final options = List<String>.from(distractors)..insert(correctIdx, correctText);

      list.add(
        Question(
          id: '${slug}_m$n',
          question: stem,
          options: options,
          correctOptionIndex: correctIdx,
          difficulty: QuestionDifficulty.medium,
          topic: sub,
          explanation: 'Applying $sub step-by-step prevents common intermediate mistakes in $skillTitle.',
        ),
      );
    }

    for (int i = 1; i <= hardCount; i++) {
      final n = i + idOffset;
      final sub = advList[(i - 1) % advList.length];
      final stem = hardTemplates[(i - 1) % hardTemplates.length]
          .replaceAll('{skill}', skillTitle)
          .replaceAll('{sub}', sub)
          .replaceAll('{cat}', category);
      final correctIdx = (i + 2) % 4;
      final distractors = [
        'Ignoring edge cases and relying on surface-level shortcuts',
        'Skipping validation when complexity increases',
        'Treating all scenarios as identical without analysis',
      ];
      final correctText =
          'Systematic analysis, edge-case checks, and deep mastery of $sub';
      final options = List<String>.from(distractors)..insert(correctIdx, correctText);

      list.add(
        Question(
          id: '${slug}_h$n',
          question: stem,
          options: options,
          correctOptionIndex: correctIdx,
          difficulty: QuestionDifficulty.hard,
          topic: sub,
          explanation: 'Advanced $skillTitle proficiency depends on rigorous analysis of $sub and edge cases.',
        ),
      );
    }

    return list;
  }
}
