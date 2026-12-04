// ── WorksheetImprovementScreen ────────────────────────────────────────────────
//
// PHASE 7 + PHASE 10 of the Worksheet Prompt Generator: "Improve My Worksheet
// Idea". This is the one workflow allowed to suggest content changes — but it
// must never apply them silently. The user must accept, reject or edit each
// suggestion and explicitly approve before the final master prompt can be
// generated (Phase 7: "Only after explicit user approval...").

import 'dart:io';

import 'package:flutter/material.dart';

import 'api_key_store.dart';
import 'theme.dart';
import 'worksheet_image_analyzer.dart';
import 'worksheet_improvement_prompt_builder.dart';
import 'worksheet_shared_ui.dart';

class WorksheetImprovementScreen extends StatefulWidget {
  final ApiKeyStore keyStore;
  const WorksheetImprovementScreen({super.key, required this.keyStore});

  @override
  State<WorksheetImprovementScreen> createState() => _WorksheetImprovementScreenState();
}

class _WorksheetImprovementScreenState extends State<WorksheetImprovementScreen> {
  File? _image;
  String? _mimeType;
  WorksheetImageAnalysis? _analysis;
  String? _finalPrompt;
  bool _busy = false;
  bool _reviewApproved = false;
  String _status = '';

  final List<TextEditingController> _suggestionControllers = [];
  final _customInstructionsCtrl = TextEditingController();

  int get _stepIndex {
    if (_finalPrompt != null) return 3;
    if (_analysis != null) return 2;
    if (_image != null) return 1;
    return 0;
  }

  @override
  void dispose() {
    for (final c in _suggestionControllers) {
      c.dispose();
    }
    _customInstructionsCtrl.dispose();
    super.dispose();
  }

  void _clearSuggestionControllers() {
    for (final c in _suggestionControllers) {
      c.dispose();
    }
    _suggestionControllers.clear();
  }

  Future<void> _onPick() async {
    try {
      final picked = await pickWorksheetImage();
      if (picked == null) return;
      setState(() {
        _image = File(picked.path);
        _mimeType = worksheetMimeTypeForPath(picked.path);
        _analysis = null;
        _finalPrompt = null;
        _reviewApproved = false;
        _status = '';
        _clearSuggestionControllers();
      });
    } catch (e) {
      setState(() => _status = '❌ Could not open the image picker: $e');
    }
  }

  Future<void> _onAnalyze() async {
    final image = _image;
    final mimeType = _mimeType;
    if (image == null || mimeType == null) {
      setState(() => _status = '❌ Please select an inspiration screenshot first.');
      return;
    }
    setState(() {
      _busy = true;
      _status = '';
      _analysis = null;
      _finalPrompt = null;
      _reviewApproved = false;
    });
    try {
      final bytes = await image.readAsBytes();
      final analysis = await analyzeWorksheetImage(
        imageBytes: bytes,
        mimeType: mimeType,
        apiKey: widget.keyStore.getGeminiApiKey(),
        mode: WorksheetAnalysisMode.improvement,
        onWait: (msg) {
          if (mounted) setState(() => _status = msg);
        },
      );
      if (!mounted) return;
      _clearSuggestionControllers();
      for (final s in analysis.improvementSuggestions) {
        _suggestionControllers.add(TextEditingController(text: s.suggestion));
      }
      setState(() {
        _analysis = analysis;
        _status = analysis.improvementSuggestions.isEmpty
            ? '✅ Analysis complete — no specific suggestions were generated; '
                'you can still add your own instructions below.'
            : '✅ Analysis complete. Review the suggestions below, then approve to continue.';
      });
    } catch (e) {
      if (mounted) setState(() => _status = '❌ ${worksheetErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onGeneratePrompt() {
    final analysis = _analysis;
    if (analysis == null || !_reviewApproved) return;
    try {
      final approved = <WorksheetSuggestion>[];
      for (var i = 0; i < analysis.improvementSuggestions.length; i++) {
        final s = analysis.improvementSuggestions[i];
        s.editedText = _suggestionControllers[i].text.trim();
        if (s.accepted && s.editedText.isNotEmpty) approved.add(s);
      }
      final prompt = WorksheetImprovementPromptBuilder.build(
        analysis,
        approvedSuggestions: approved,
        customInstructions: _customInstructionsCtrl.text.trim(),
      );
      if (prompt.trim().isEmpty) {
        setState(() => _status = '❌ The generated prompt was empty. Please try analysing again.');
        return;
      }
      setState(() {
        _finalPrompt = prompt;
        _status = '✅ Prompt ready — scroll down to copy it.';
      });
    } catch (e) {
      setState(() => _status = '❌ ${worksheetErrorMessage(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final analysis = _analysis;
    return Scaffold(
      appBar: AppBar(title: const Text('Improve My Worksheet Idea')),
      body: Column(
        children: [
          StepBar(
            steps: const ['Image', 'Analyse', 'Approve', 'Prompt'],
            current: _stepIndex,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text(
                  'Analyse a worksheet inspiration screenshot, review suggested '
                  'improvements, and generate a branded master prompt once you '
                  'approve them.',
                  style: AppText.hint,
                ),
                const SizedBox(height: 16),
                WorksheetImagePicker(
                  image: _image,
                  onPick: _busy ? () {} : _onPick,
                  label: 'Worksheet inspiration screenshot',
                ),
                if (_image != null && !_busy && _finalPrompt == null) ...[
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: analysis == null ? 'Analyse Idea' : 'Re-analyse Idea',
                    icon: Icons.auto_awesome,
                    onPressed: _onAnalyze,
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 16),
                  WorksheetProgressCard(
                    message: _status.isEmpty ? 'Analysing worksheet idea...' : _status,
                  ),
                ],
                if (analysis != null && !_busy) ...[
                  const SizedBox(height: 20),
                  const SectionTitle('What Gemini found'),
                  AppCard(
                    child: Text(
                      [
                        if (analysis.topic.isNotEmpty) 'Topic: ${analysis.topic}',
                        if (analysis.learningObjective.isNotEmpty)
                          'Learning objective: ${analysis.learningObjective}',
                        if (analysis.ageSuitability.isNotEmpty)
                          'Age suitability: ${analysis.ageSuitability}',
                      ].join('\n'),
                      style: AppText.bodySmall,
                    ),
                  ),
                  if (analysis.improvementSuggestions.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const SectionTitle('Suggested improvements — review each one'),
                    ...List.generate(analysis.improvementSuggestions.length, (i) {
                      final s = analysis.improvementSuggestions[i];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Checkbox(
                                    value: s.accepted,
                                    onChanged: (v) => setState(() {
                                      s.accepted = v ?? true;
                                      _reviewApproved = false;
                                    }),
                                  ),
                                  Expanded(
                                    child: Text(
                                      s.category.isEmpty ? 'Suggestion' : s.category,
                                      style: AppText.subtitle,
                                    ),
                                  ),
                                ],
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 4, right: 4),
                                child: TextField(
                                  controller: _suggestionControllers[i],
                                  maxLines: 3,
                                  minLines: 1,
                                  style: AppText.body,
                                  enabled: s.accepted,
                                  onChanged: (_) => setState(() => _reviewApproved = false),
                                  decoration: const InputDecoration(
                                    isDense: true,
                                    hintText: 'Edit this suggestion, or uncheck to reject it',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 4),
                  const Text('Your own instructions (optional)', style: AppText.section),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _customInstructionsCtrl,
                    maxLines: 3,
                    minLines: 2,
                    onChanged: (_) => setState(() => _reviewApproved = false),
                    decoration: const InputDecoration(
                      hintText: 'Add anything else you want changed or kept.',
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_finalPrompt == null) ...[
                    CheckboxListTile(
                      value: _reviewApproved,
                      onChanged: (v) => setState(() => _reviewApproved = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'I have reviewed the suggestions above (accepted, rejected '
                        'or edited as needed) and approve generating the final prompt.',
                        style: AppText.bodySmall,
                      ),
                    ),
                    const SizedBox(height: 4),
                    PrimaryButton(
                      label: 'Generate Final Prompt',
                      icon: Icons.description_outlined,
                      onPressed: _reviewApproved ? _onGeneratePrompt : null,
                    ),
                  ],
                ],
                if (_finalPrompt != null) ...[
                  const SizedBox(height: 20),
                  WorksheetFinalPromptView(prompt: _finalPrompt!),
                ],
                if (_status.isNotEmpty && !_busy) ...[
                  const SizedBox(height: 16),
                  StatusBar(message: _status),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
