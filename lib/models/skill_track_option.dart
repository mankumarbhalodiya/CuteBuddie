import 'package:flutter/material.dart';

class TrackTopicNode {
  final String title;
  final String description;
  final bool isRecommended; // roadmap.sh style: Recommended vs Alternative/Optional
  final List<String> subtopics;
  final String? projectMilestone;
  final String? officialDocUrl;

  const TrackTopicNode({
    required this.title,
    required this.description,
    this.isRecommended = true,
    this.subtopics = const [],
    this.projectMilestone,
    this.officialDocUrl,
  });
}

class TrackStage {
  final int stageNumber;
  final String title;
  final String description;
  final String estimatedDuration;
  final List<TrackTopicNode> nodes;

  const TrackStage({
    required this.stageNumber,
    required this.title,
    required this.description,
    required this.estimatedDuration,
    required this.nodes,
  });

  int get totalTopics => nodes.length;
}

class SkillTrackOption {
  final String id;
  final String title;
  final String subtitle;
  final String badge;
  final String description;
  final IconData icon;
  final String estimatedDuration;
  final String difficultyLevel;
  final String targetRole;
  final List<String> careerOutcomes;
  final List<TrackStage> stages;

  const SkillTrackOption({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.description,
    required this.icon,
    required this.estimatedDuration,
    required this.difficultyLevel,
    required this.targetRole,
    required this.careerOutcomes,
    required this.stages,
  });

  int get totalStages => stages.length;
  int get totalNodes => stages.fold(0, (sum, stage) => sum + stage.nodes.length);
}
