// ── WorksheetConversionScreen ─────────────────────────────────────────────────
//
// PHASE 6 + PHASE 10 of the Worksheet Prompt Generator: "Convert My
// Worksheet". Adds one thing Workflow 1 does not need: when Gemini flags part
// of the photographed worksheet as unclear, the user can correct or confirm
// it before the final prompt is generated (Phase 6).

import 'dart:io';

import 'package:flutter/material.dart';

import 'api_key_store.dart';
import 'theme.dart';
import 'worksheet_conversion_prompt_builder.dart';
import 'worksheet_image_analyzer.dart';
import 'worksheet_shared_ui.dart';

class WorksheetConversionScreen extends StatefulWidget {
  final ApiKeyStore keyStore;
  const WorksheetConversionScreen({super.key, required this.keyStore});

  @override
  State<WorksheetConversionScreen> createState() => _WorksheetConversionScreenState();
}

class _WorksheetConversionScreenState extends State<WorksheetConversionScreen> {
  File? _image;
  String? _mimeType;
  WorksheetImageAnalysis? _analysis;
  String? _finalPrompt;
  bool _busy = false;
  String _status = '';

  final Map<String, TextEditingController> _corrections = {};

  int get _stepIndex {
    if (_finalPrompt != null) return 3;
    if (_analysis != null) return 2;
    if (_image != null) return 1;
    return 0;
  }

  @override
  void dispose() {
    for (final c in _corrections.values) {
      c.dispose();
    }
    super.dispose();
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
        for (final c in _corrections.values) {
          c.dispose();
        }
        _corrections.clear();
      });
    } catch (e) {
      setState(() => _status = '❌ Could not open the image picker: $e');
    }
  }

  Future<void> _onAnalyze() async {
    final image = _image;
    final mimeType = _mimeType;
    if (image == null || mimeType == null) {
      setState(() => _status = '❌ Please select a photo of the worksheet first.');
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
        mode: WorksheetAnalysisMode.conversion,
        onWait: (msg) {
          if (mounted) setState(() => _status = msg);
        },
      );
      if (!mounted) return;
      for (final note in analysis.unclearNotes) {
        _corrections[note] = TextEditingController(text: note);
      }
      setState(() {
        _analysis = analysis;
        _status = analysis.unclearNotes.isEmpty
            ? '✅ Analysis complete.'
            : '⚠️ Some text was unclear — please review and correct it below '
                'before generating the prompt.';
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
      final corrections = <String, String>{
        for (final entry in _corrections.entries) entry.key: entry.value.text.trim(),
      };
      final prompt = WorksheetConversionPromptBuilder.build(
        analysis,
        userCorrections: corrections,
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
      appBar: AppBar(title: const Text('Convert My Worksheet')),
      body: Column(
        children: [
          StepBar(
            steps: const ['Photo', 'Analyse', 'Confirm', 'Prompt'],
            current: _stepIndex,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              children: [
                const Text(
                  'Convert a photograph of a manually prepared worksheet into a '
                  'professionally styled, permanently branded worksheet.',
                  style: AppText.hint,
                ),
                const SizedBox(height: 16),
                WorksheetImagePicker(
                  image: _image,
                  onPick: _busy ? () {} : _onPick,
                  label: 'Photo of the original worksheet',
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
                    message: _status.isEmpty ? 'Analysing worksheet photo...' : _status,
                  ),
                ],
                if (analysis != null && !_busy) ...[
                  const SizedBox(height: 20),
                  const SectionTitle('What Gemini found'),
                  AppCard(
                    child: Text(analysis.toPromptBlock(), style: AppText.bodySmall),
                  ),
                  if (_corrections.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    const SectionTitle('Confirm or correct unclear text'),
                    ..._corrections.entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Gemini read: "${entry.key}"', style: AppText.small),
                              const SizedBox(height: 6),
                              TextField(
                                controller: entry.value,
                                style: AppText.body,
                                decoration: const InputDecoration(
                                  isDense: true,
                                  hintText: 'Correct this text, or leave as-is to confirm it',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_finalPrompt == null) ...[
                    const SizedBox(height: 10),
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
