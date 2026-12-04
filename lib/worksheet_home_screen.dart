// ── WorksheetPromptGeneratorHome ──────────────────────────────────────────────
//
// PHASE 2 + PHASE 3 of the Worksheet Prompt Generator.
//
// The dashboard's "Image" menu item now opens this screen instead of the old
// single-screen Image Prompt Generator. It never generates or edits a
// worksheet image itself — every workflow below only produces a PROMPT for an
// external image-generation tool.
//
// Reuses the existing design language (`theme.dart`: AppColors, AppText,
// SectionTitle) rather than introducing a new visual style, matching the
// rest of the app (see `home_screen.dart`'s own nav cards).

import 'package:flutter/material.dart';

import 'theme.dart';

typedef WorksheetNavCallback = void Function();

class WorksheetPromptGeneratorHome extends StatelessWidget {
  final WorksheetNavCallback onColourMyWorksheet;
  final WorksheetNavCallback onConvertMyWorksheet;
  final WorksheetNavCallback onImproveMyWorksheetIdea;

  const WorksheetPromptGeneratorHome({
    super.key,
    required this.onColourMyWorksheet,
    required this.onConvertMyWorksheet,
    required this.onImproveMyWorksheetIdea,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Worksheet Prompt Generator')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Worksheet Prompt Generator',
              style: AppText.screenTitle,
            ),
            const SizedBox(height: 6),
            const Text(
              'Choose a workflow. Each one analyses an image you upload and '
              'produces one complete, copy-ready prompt for your external '
              'image-generation tool — this app does not generate or edit '
              'worksheet images itself.',
              style: AppText.hint,
            ),
            const SizedBox(height: 24),
            const SectionTitle('Workflows'),
            _WorksheetWorkflowCard(
              icon: Icons.palette_outlined,
              iconColor: const Color(0xFFE8A87C),
              title: 'Colour My Worksheet',
              description:
                  'Transform a black-and-white worksheet into a colourful Fun '
                  'Learning With Palak worksheet while preserving its '
                  'original content.',
              onTap: onColourMyWorksheet,
            ),
            const SizedBox(height: 12),
            _WorksheetWorkflowCard(
              icon: Icons.auto_fix_high_outlined,
              iconColor: const Color(0xFFB8D8E8),
              title: 'Convert My Worksheet',
              description:
                  'Convert a photograph of an existing worksheet into a '
                  'professionally styled worksheet using our permanent brand '
                  'theme.',
              onTap: onConvertMyWorksheet,
            ),
            const SizedBox(height: 12),
            _WorksheetWorkflowCard(
              icon: Icons.lightbulb_outline,
              iconColor: const Color(0xFFD8C8E8),
              title: 'Improve My Worksheet Idea',
              description:
                  'Analyse a worksheet inspiration screenshot, suggest '
                  'improvements and generate a branded master prompt after '
                  'approval.',
              onTap: onImproveMyWorksheetIdea,
            ),
          ],
        ),
      ),
    );
  }
}

class _WorksheetWorkflowCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _WorksheetWorkflowCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.description,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 26, color: AppColors.text),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppText.screenTitle.copyWith(fontSize: 17)),
                    const SizedBox(height: 6),
                    Text(description, style: AppText.hint),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: AppColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}
