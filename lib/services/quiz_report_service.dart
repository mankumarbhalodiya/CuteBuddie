import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/assessment.dart';
import '../models/assessment_result.dart';
import '../models/course_roadmap.dart';
import '../models/user_profile.dart';
import 'api_service.dart';

class QuizPdfQuestionItem {
  final String question;
  final List<String> options;
  final int? selectedOptionIndex;
  final int correctOptionIndex;
  final String explanation;

  const QuizPdfQuestionItem({
    required this.question,
    required this.options,
    required this.selectedOptionIndex,
    required this.correctOptionIndex,
    required this.explanation,
  });

  bool get isCorrect => selectedOptionIndex == correctOptionIndex;

  Map<String, dynamic> toJson() => {
        'question': question,
        'options': options,
        'selectedOptionIndex': selectedOptionIndex,
        'correctOptionIndex': correctOptionIndex,
        'explanation': explanation,
      };

  factory QuizPdfQuestionItem.fromJson(Map<String, dynamic> json) {
    return QuizPdfQuestionItem(
      question: (json['question'] as String?) ?? '',
      options: ((json['options'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      selectedOptionIndex: (json['selectedOptionIndex'] as num?)?.toInt(),
      correctOptionIndex: (json['correctOptionIndex'] as num?)?.toInt() ?? 0,
      explanation: (json['explanation'] as String?) ?? '',
    );
  }
}

class QuizPdfReport {
  final String subjectName;
  final String category;
  final int scorePercentage;
  final int earnedPoints;
  final int totalPoints;
  final String level;
  final DateTime completedAt;
  final List<QuizPdfQuestionItem> items;

  const QuizPdfReport({
    required this.subjectName,
    required this.category,
    required this.scorePercentage,
    required this.earnedPoints,
    required this.totalPoints,
    required this.level,
    required this.completedAt,
    required this.items,
  });

  Map<String, dynamic> toJson() => {
        'subjectName': subjectName,
        'category': category,
        'scorePercentage': scorePercentage,
        'earnedPoints': earnedPoints,
        'totalPoints': totalPoints,
        'level': level,
        'completedAt': completedAt.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
      };

  /// Returns (earnedMarks, totalMarks) normalized to 1 mark per question (15 total).
  (int, int) get normalizedMarks {
    if (items.isNotEmpty) {
      final correct = items.where((i) => i.isCorrect).length;
      return (correct, items.length);
    }
    if (totalPoints == 15) {
      return (earnedPoints.clamp(0, 15), 15);
    }
    if (totalPoints > 0) {
      final scaled = ((earnedPoints / totalPoints) * 15).round().clamp(0, 15);
      return (scaled, 15);
    }
    final fromPct = ((scorePercentage / 100.0) * 15).round().clamp(0, 15);
    return (fromPct, 15);
  }

  factory QuizPdfReport.fromJson(Map<String, dynamic> json) {
    final parsedItems = ((json['items'] as List?) ?? const [])
        .map((e) => QuizPdfQuestionItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final rawEarned = (json['earnedPoints'] as num?)?.toInt() ?? 0;
    final rawTotal = (json['totalPoints'] as num?)?.toInt() ?? 0;
    final pct = (json['scorePercentage'] as num?)?.toInt() ?? 0;
    final int normalizedTotal;
    final int normalizedEarned;
    if (parsedItems.isNotEmpty) {
      normalizedTotal = parsedItems.length;
      normalizedEarned = parsedItems.where((i) => i.isCorrect).length;
    } else if (rawTotal == 15) {
      normalizedTotal = 15;
      normalizedEarned = rawEarned.clamp(0, 15);
    } else if (rawTotal > 0) {
      normalizedTotal = 15;
      normalizedEarned = ((rawEarned / rawTotal) * 15).round().clamp(0, 15);
    } else {
      normalizedTotal = 15;
      normalizedEarned = ((pct / 100.0) * 15).round().clamp(0, 15);
    }
    return QuizPdfReport(
      subjectName: (json['subjectName'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'General',
      scorePercentage: pct,
      earnedPoints: normalizedEarned,
      totalPoints: normalizedTotal,
      level: (json['level'] as String?) ?? 'Beginner',
      completedAt:
          DateTime.tryParse(json['completedAt']?.toString() ?? '') ??
              DateTime.now(),
      items: parsedItems,
    );
  }
}

class QuizReportService {
  QuizReportService._();
  static final QuizReportService instance = QuizReportService._();

  static const String _prefsKeyPrefix = 'quiz_pdf_reports_v1_';
  final Map<String, QuizPdfReport> _reports = {};
  int? _loadedUserId;

  String _storageKey(int userId) => '$_prefsKeyPrefix$userId';

  Future<void> initFromLocal([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    if (_loadedUserId == uid && _reports.isNotEmpty) return;
    _loadedUserId = uid;
    _reports.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(uid));
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        decoded.forEach((k, v) {
          _reports[k] = QuizPdfReport.fromJson(
            Map<String, dynamic>.from(v as Map),
          );
        });
      }
    } catch (e) {
      debugPrint('[QuizReportService] initFromLocal skipped: $e');
    }
  }

  Future<void> _persistLocal([int? userId]) async {
    final uid = userId ?? _loadedUserId ?? ApiService.instance.currentUserId;
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = _reports.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_storageKey(uid), jsonEncode(map));
    } catch (e) {
      debugPrint('[QuizReportService] persistLocal skipped: $e');
    }
  }

  void resetInMemory() {
    _reports.clear();
    _loadedUserId = null;
  }

  Future<void> syncFromBackend([int? userId]) async {
    final uid = userId ?? ApiService.instance.currentUserId;
    await initFromLocal(uid);
    final rows = await ApiService.instance.fetchQuizReports(uid);
    if (rows == null || rows.isEmpty) return;

    bool changed = false;
    for (final row in rows) {
      final rawReport = row['report_json'];
      Map<String, dynamic>? reportMap;
      if (rawReport is String && rawReport.isNotEmpty) {
        try {
          final decoded = jsonDecode(rawReport);
          if (decoded is Map) {
            reportMap = Map<String, dynamic>.from(decoded);
          }
        } catch (_) {}
      } else if (rawReport is Map) {
        reportMap = Map<String, dynamic>.from(rawReport);
      }
      if (reportMap == null) continue;

      final report = QuizPdfReport.fromJson(reportMap);
      final key = (report.subjectName.isNotEmpty
              ? report.subjectName
              : (row['subject_name']?.toString() ?? ''))
          .trim()
          .toLowerCase();
      if (key.isEmpty) continue;

      final existing = _reports[key];
      if (existing == null ||
          (existing.items.isEmpty && report.items.isNotEmpty) ||
          report.completedAt.isAfter(existing.completedAt)) {
        _reports[key] = report;
        changed = true;
      }
    }

    if (changed) {
      await _persistLocal(uid);
    }
  }

  Future<void> clearAllLocalReports([int? userId]) async {
    final uid = userId ?? _loadedUserId ?? ApiService.instance.currentUserId;
    _reports.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey(uid));
    } catch (_) {}
  }

  QuizPdfReport? getReportForSubject(String subjectTitle) {
    final key = subjectTitle.trim().toLowerCase();
    return _reports[key];
  }

  Future<QuizPdfReport> saveReportFromAssessment({
    required Assessment assessment,
    required AssessmentResult result,
    required Map<String, int> userAnswers,
    bool syncRemote = true,
  }) async {
    final items = assessment.questions.map((q) {
      return QuizPdfQuestionItem(
        question: q.question,
        options: q.options,
        selectedOptionIndex: userAnswers[q.id],
        correctOptionIndex: q.correctOptionIndex,
        explanation: q.explanation,
      );
    }).toList();

    final report = QuizPdfReport(
      subjectName: result.skillTitle,
      category: result.skillCategory,
      scorePercentage: result.percentage.toInt(),
      earnedPoints: result.earnedPoints,
      totalPoints: result.totalPoints,
      level: result.level.displayName,
      completedAt: result.completedAt,
      items: items,
    );

    _reports[result.skillTitle.trim().toLowerCase()] = report;
    await _persistLocal();

    if (syncRemote) {
      ApiService.instance.saveQuizReport(
        subjectName: report.subjectName,
        category: report.category,
        scorePercentage: report.scorePercentage,
        earnedPoints: report.earnedPoints,
        totalPoints: report.totalPoints,
        level: report.level,
        report: report.toJson(),
      );
    }

    return report;
  }

  /// Generates a simple, clean PDF 1.4 document with questions, options, and answers.
  Uint8List generatePdfBytes(QuizPdfReport report) {
    final (marksEarned, marksTotal) = report.normalizedMarks;
    final dateText = report.completedAt.toLocal().toString().split('.').first;
    final lines = <String>[
      '${report.subjectName} - Quiz Report',
      'Marks: $marksEarned/$marksTotal   Date: $dateText',
      '========================================================================',
      '',
    ];

    const optionLabels = ['A', 'B', 'C', 'D'];
    for (int i = 0; i < report.items.length; i++) {
      final item = report.items[i];
      lines.add('${i + 1}. ${item.question}');
      for (int j = 0; j < item.options.length; j++) {
        final label = j < optionLabels.length ? optionLabels[j] : '${j + 1}';
        lines.add('   $label) ${item.options[j]}');
      }
      final sel = item.selectedOptionIndex != null &&
              item.selectedOptionIndex! < item.options.length
          ? '${item.selectedOptionIndex! < optionLabels.length ? optionLabels[item.selectedOptionIndex!] : ''} - ${item.options[item.selectedOptionIndex!]}'
          : 'Not answered';
      final corr = item.correctOptionIndex < item.options.length
          ? '${item.correctOptionIndex < optionLabels.length ? optionLabels[item.correctOptionIndex] : ''} - ${item.options[item.correctOptionIndex]}'
          : '';
      lines.add('   Your Answer: $sel');
      lines.add('   Correct Answer: $corr');
      lines.add('');
    }

    return _buildPdfFromLines(lines, '${report.subjectName} Quiz Report');
  }

  static const MethodChannel _filesChannel =
      MethodChannel('com.cutebuddie.app/files');

  Future<String> _writePdfBytesToFile(Uint8List bytes, String fileName) async {
    try {
      final saved = await _filesChannel.invokeMethod<String>(
        'savePdfToDownloads',
        {'fileName': fileName, 'bytes': bytes},
      );
      if (saved != null && saved.isNotEmpty) {
        return saved;
      }
    } catch (_) {
      // Fall back on non-Android platforms or unit tests
    }
    try {
      final downloadsDir = Directory('/storage/emulated/0/Download');
      if (await downloadsDir.exists()) {
        final file = File('${downloadsDir.path}/$fileName');
        await file.writeAsBytes(bytes, flush: true);
        return file.path;
      }
    } catch (_) {}
    final dir = Directory.systemTemp;
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<bool> openLastDownloadedPdf([String? targetPath]) async {
    try {
      final ok = await _filesChannel.invokeMethod<bool>(
        'openPdf',
        {'target': ?targetPath},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  Uint8List _buildPdfFromLines(List<String> lines, String fallbackTitle) {
    final wrapped = <String>[];
    for (final line in lines) {
      if (line.length <= 82) {
        wrapped.add(line);
      } else {
        String remaining = line;
        while (remaining.length > 82) {
          int splitAt = remaining.lastIndexOf(' ', 82);
          if (splitAt <= 0) splitAt = 82;
          wrapped.add(remaining.substring(0, splitAt).trimRight());
          remaining = remaining.substring(splitAt).trimLeft();
        }
        if (remaining.isNotEmpty) wrapped.add(remaining);
      }
    }

    final pages = <List<String>>[];
    for (int i = 0; i < wrapped.length; i += 44) {
      pages.add(wrapped.sublist(i, (i + 44 < wrapped.length) ? i + 44 : wrapped.length));
    }
    if (pages.isEmpty) pages.add([fallbackTitle]);

    String escapePdf(String s) => s
        .replaceAll('\\', '\\\\')
        .replaceAll('(', '\\(')
        .replaceAll(')', '\\)')
        .replaceAll(RegExp(r'[^\x20-\x7E]'), ' ');

    final objects = <String>[];
    final pageIds = <int>[];
    int nextId = 4;
    final pageObjects = <String>[];
    for (final pageLines in pages) {
      final contentId = nextId++;
      final pageId = nextId++;
      pageIds.add(pageId);

      final sb = StringBuffer('BT\n/F1 10 Tf\n48 790 Td\n14 TL\n');
      for (final l in pageLines) {
        sb.writeln('(${escapePdf(l)}) Tj T*');
      }
      sb.writeln('ET');
      final stream = sb.toString();
      pageObjects.add(
        '$contentId 0 obj\n<< /Length ${stream.length} >>\nstream\n$stream\nendstream\nendobj\n',
      );
      pageObjects.add(
        '$pageId 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 3 0 R >> >> /Contents $contentId 0 R >>\nendobj\n',
      );
    }

    objects.add('1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n');
    objects.add(
      '2 0 obj\n<< /Type /Pages /Kids [${pageIds.map((id) => '$id 0 R').join(' ')}] /Count ${pageIds.length} >>\nendobj\n',
    );
    objects.add(
      '3 0 obj\n<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>\nendobj\n',
    );
    objects.addAll(pageObjects);

    final pdf = StringBuffer('%PDF-1.4\n');
    final offsets = <int>[0];
    for (final obj in objects) {
      offsets.add(pdf.length);
      pdf.write(obj);
    }
    final xrefOffset = pdf.length;
    pdf.writeln('xref');
    pdf.writeln('0 ${objects.length + 1}');
    pdf.writeln('0000000000 65535 f ');
    for (int i = 1; i < offsets.length; i++) {
      pdf.writeln('${offsets[i].toString().padLeft(10, '0')} 00000 n ');
    }
    pdf.writeln('trailer');
    pdf.writeln('<< /Size ${objects.length + 1} /Root 1 0 R >>');
    pdf.writeln('startxref');
    pdf.writeln('$xrefOffset');
    pdf.writeln('%%EOF');

    return Uint8List.fromList(utf8.encode(pdf.toString()));
  }

  Future<String> exportPdfToFile(QuizPdfReport report) async {
    final bytes = generatePdfBytes(report);
    final safeName = report.subjectName
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = '${safeName}_quiz_report.pdf';
    return _writePdfBytesToFile(bytes, fileName);
  }

  /// Generates and saves a complete PDF summary of the user's profile,
  /// enrolled roadmaps, module progress, and quiz scores.
  Future<String> exportUserSummaryPdf({
    required UserProfile profile,
    required List<EnrolledCourse> courses,
    required String learningLevel,
  }) async {
    final lines = <String>[
      'CuteBuddie - Learning & Roadmap Summary (PDF)',
      'Generated: ${DateTime.now().toLocal().toString().split('.').first}',
      '------------------------------------------------------------',
      'Name: ${profile.username}',
      'Email: ${profile.email}',
      'Auto-Calculated Learning Level: $learningLevel',
      'Enrolled Subjects: ${courses.length}',
      '------------------------------------------------------------',
      '',
    ];

    if (courses.isEmpty) {
      lines.add('No enrolled roadmaps yet.');
    } else {
      for (int i = 0; i < courses.length; i++) {
        final c = courses[i];
        final pct = (c.progressPercentage * 100).round();
        lines.add('${i + 1}. ${c.title} (${c.category})');
        lines.add(
          '   Roadmap Progress: $pct% (${c.completedPhasesCount}/${c.phases.length} modules)',
        );
        if (c.quizScore != null) {
          lines.add(
            '   Quiz Score: ${c.quizScore}% | Level: ${c.quizLevel ?? 'Evaluated'}',
          );
        } else {
          lines.add('   Quiz Score: Not completed');
        }
        for (int p = 0; p < c.phases.length; p++) {
          final done = c.completedPhaseIndices.contains(p);
          lines.add('   [${done ? 'x' : ' '}] Module ${p + 1}: ${c.phases[p].title}');
        }
        lines.add('');
      }
    }

    final bytes = _buildPdfFromLines(lines, 'CuteBuddie Learning Summary');
    final safeUser = profile.username
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final fileName = '${safeUser.isEmpty ? 'user' : safeUser}_learning_summary.pdf';
    return _writePdfBytesToFile(bytes, fileName);
  }
}
