// ── WorksheetColourScreen ─────────────────────────────────────────────────────
//
// PHASE 5 + PHASE 10 of the Worksheet Prompt Generator: "Colour My Worksheet".
//
// One StatefulWidget holds every step (image -> analyse -> review -> prompt)
// so the generated prompt is never lost by navigating between steps
// (Phase 10) — there is no intermediate Navigator.push to lose state to.

import 'dart:io';

import 'package:flutter/material.dart';

import 'api_key_store.dart';
import 'theme.dart';
import 'worksheet_colour_prompt_builder.dart';
import 'worksheet_image_analyzer.dart';
import 'worksheet_shared_ui.dart';

class WorksheetColourScreen extends StatefulWidget {
  final ApiKeyStore keyStore;
  const WorksheetColourScreen({super.key, required this.keyStore});

  @override
  State<WorksheetColourScreen> createState() => _WorksheetColourScreenState();
}

class _WorksheetColourScreenState extends State<WorksheetColourScreen> {
  File? _image;
  String? _mimeType;
  WorksheetImageAnalysis? _analysis;
  String? _finalPrompt;
  bool _busy = false;
  String _status = '';

  int get _stepIndex {
    if (_finalPrompt != null) return 3;
    if (_analysis != null) return 2;
    if (_image != null) return 1;
    return 0;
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
        _status = '';
      });
    } catch (e) {
      setState(() => _status = '❌ Could not open the image picker: $e');
    }
  }

  Future<void> _onAnalyze() async {
    final image = _image;
    final mimeType = _mimeType;
    if (image == null || mimeType == null) {
      setState(() => _status = '❌ Please select a worksheet image first.');
      return;
    }
    setState(() {
      _busy = true;
      _status = '';
      _analysis = null;
      _finalPrompt = null;
    });
    try {
      final bytes = await image.readAsBytes();
      final analysis = await analyzeWorksheetImage(
        imageBytes: bytes,
        mimeType: mimeType,
        apiKey: widget.keyStore.getGeminiApiKey(),
        mode: WorksheetAnalysisMode.colour,
        onWait: (msg) {
          if (mounted) setState(() => _status = msg);
        },
      );
      if (!mounted) return;
      setState(() {
        _analysis = analysis;
        _status = analysis.unclearNotes.isEmpty
            ? '✅ Analysis complete.'
            : '⚠️ Analysis complete — some parts were flagged as unclear below.';
      });
    } catch (e) {
      if (mounted) setState(() => _status = '❌ ${worksheetErrorMessage(e)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onGeneratePrompt() {
    final analysis = _analysis;
    if (analysis == null) return;
    try {
      final prompt = WorksheetColourPromptBuilder.build(analysis);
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
      appBar: AppBar(title: const Text('Colour My Worksheet')),
      body: Column(
        children: [
          StepBar(
            steps: const ['Image', 'Analyse', 'Review', 'Prompt'],
            current: _stepIndex,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text(
                  'Transform a black-and-white worksheet into a colourful Fun '
                  'Learning With Palak worksheet while preserving its original '
                  'content exactly.',
                  style: AppText.hint,
                ),
                const SizedBox(height: 16),
                WorksheetImagePicker(
                  image: _image,
                  onPick: _busy ? () {} : _onPick,
                  label: 'Original black-and-white worksheet',
                ),
                if (_image != null && !_busy && _finalPrompt == null) ...[
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: analysis == null ? 'Analyse Worksheet' : 'Re-analyse Worksheet',
                    icon: Icons.auto_awesome,
                    onPressed: _onAnalyze,
                  ),
                ],
                if (_busy) ...[
                  const SizedBox(height: 16),
                  WorksheetProgressCard(
                    message: _status.isEmpty ? 'Analysing worksheet...' : _status,
                  ),
                ],
                if (analysis != null && !_busy) ...[
                  const SizedBox(height: 20),
                  const SectionTitle('What Gemini found'),
                  AppCard(
                    child: Text(
                      analysis.toPromptBlock(),
                      style: AppText.bodySmall,
                    ),
                  ),
                  if (analysis.unclearNotes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    WorksheetUnclearNotesCard(notes: analysis.unclearNotes),
                  ],
                  if (_finalPrompt == null) ...[
                    const SizedBox(height: 14),
                    PrimaryButton(
                      label: 'Generate Prompt',
                      icon: Icons.description_outlined,
                      onPressed: _onGeneratePrompt,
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
