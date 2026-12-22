import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../services/api_service.dart';
import '../../services/settings_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/ambient_background.dart';

class ReportProblemScreen extends StatefulWidget {
  final String mode;

  const ReportProblemScreen({
    super.key,
    this.mode = 'Problem Report',
  });

  @override
  State<ReportProblemScreen> createState() => _ReportProblemScreenState();
}

class _ReportProblemScreenState extends State<ReportProblemScreen> {
  final _controller = TextEditingController();
  late String _selectedCategory;
  bool _submitting = false;

  bool get _isFeedback => widget.mode.toLowerCase().contains('feedback');

  List<String> get _categories => _isFeedback
      ? const [
          'Feature Suggestion',
          'Roadmap Content',
          'Quiz Experience',
          'UI & Design',
          'General Feedback',
        ]
      : const [
          'Quiz / Assessment',
          'Roadmap Content',
          'UI & Navigation',
          'Performance / Glitch',
          'Other Issue',
        ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categories.first;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const MethodChannel _filesChannel =
      MethodChannel('com.cutebuddie.app/files');

  Future<void> _submitReport() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please describe the details before submitting'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }

    setState(() => _submitting = true);
    final profile = SettingsService.instance.userProfile;
    final res = await ApiService.instance.submitSupportRequest(
      type: widget.mode,
      category: _selectedCategory,
      message: text,
      userEmail: profile.email,
      userName: profile.username,
    );
    if (!mounted) return;

    if (res['success'] == true && res['deliveredViaEmail'] == true) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFeedback
                ? 'Thank you! Your feedback has been sent.'
                : 'Thank you! Your problem report has been sent.',
          ),
          backgroundColor: AppTheme.matchaBrew,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
      return;
    }

    // Fallback to device mail app so the user's message still reaches support
    bool openedMail = false;
    try {
      final result = await _filesChannel.invokeMethod<bool>('openMailto', {
        'to': 'manbhalodiya22@gmail.com',
        'subject': 'CuteBuddie ${widget.mode} - $_selectedCategory',
        'body':
            'From: ${profile.username} (${profile.email})\nCategory: $_selectedCategory\n\n$text',
      });
      openedMail = result == true;
    } catch (_) {}

    if (!mounted) return;
    setState(() => _submitting = false);

    if (openedMail || res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isFeedback
                ? 'Thank you! Your feedback is ready to send.'
                : 'Thank you! Your report is ready to send.',
          ),
          backgroundColor: AppTheme.matchaBrew,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please email us at manbhalodiya22@gmail.com'),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_isFeedback ? 'Send Feedback' : 'Report a Problem'),
        centerTitle: true,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Issue Category',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _categories.map((cat) {
                    final isSelected = _selectedCategory == cat;
                    return ChoiceChip(
                      label: Text(cat),
                      selected: isSelected,
                      selectedColor: AppTheme.matchaBrew,
                      backgroundColor: Theme.of(context).cardColor,
                      labelStyle: TextStyle(
                        color: isSelected
                            ? AppTheme.white
                            : Theme.of(context).colorScheme.onSurface,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                      onSelected: (selected) {
                        if (selected) setState(() => _selectedCategory = cat);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                Text(
                  'Describe What Happened',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _controller,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    hintText: 'Please share details about what happened, steps to reproduce, or suggestions...',
                  ),
                ),
                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _submitting ? null : _submitReport,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: AppTheme.matchaBrew,
                    ),
                    child: Text(
                      _submitting
                          ? 'Sending...'
                          : (_isFeedback ? 'Send Feedback' : 'Submit Report'),
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
