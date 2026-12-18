import 'package:flutter/material.dart';

/// Represents a verified, high-quality learning resource for a specific language or technology.
class LanguageResource {
  final String title;
  final String language;
  final String category; // 'Official Docs', 'Interactive Sandboxes', 'Guides & Tutorials', 'Cheat Sheets', 'Project Templates'
  final String description;
  final String url;
  final String tag; // 'Official', 'Interactive', 'Recommended', 'Cheat Sheet'
  final IconData icon;

  const LanguageResource({
    required this.title,
    required this.language,
    required this.category,
    required this.description,
    required this.url,
    required this.tag,
    this.icon = Icons.menu_book_rounded,
  });
}
