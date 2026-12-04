// ── Worksheet Prompt Generator — shared UI pieces ────────────────────────────
//
// Small, reusable widgets shared by all three worksheet workflows (Phase 10):
// image selection + preview, a progress/status strip, and the final-prompt
// view with its Copy Prompt button and the external-image-tool notice
// (Phase 9). Built on the existing design language in `theme.dart`
// (AppColors, AppText, AppCard, PrimaryButton, SecondaryButton, StatusBar)
// rather than introducing a second visual style.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import 'theme.dart';

/// Guesses a Gemini-acceptable MIME type from a picked file's extension.
/// Reused by every workflow screen instead of three copies of the same
/// switch statement.
String worksheetMimeTypeForPath(String path) {
  final lower = path.toLowerCase();
  if (lower.endsWith('.png')) return 'image/png';
  if (lower.endsWith('.webp')) return 'image/webp';
  if (lower.endsWith('.heic')) return 'image/heic';
  if (lower.endsWith('.heif')) return 'image/heif';
  // jpg/jpeg and anything unrecognised — image_picker's camera/gallery output
  // on both platforms is JPEG by default.
  return 'image/jpeg';
}

/// Opens the device photo gallery and returns the picked image, or null if
/// the user cancelled. Gallery-only (matches every existing picker in this
/// app — `ImagePicker().pickMultiImage()` / `pickVideo(source: gallery)` in
/// `main.dart` and `video_library_store.dart`) so no new camera permission
/// needs to be declared for this feature.
Future<XFile?> pickWorksheetImage() {
  return ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 92);
}

/// Image selection + preview, with a "Replace image" action once one is
/// chosen (Phase 5/6/7: "Allow the user to replace the image before
/// proceeding").
class WorksheetImagePicker extends StatelessWidget {
  final File? image;
  final VoidCallback onPick;
  final String label;

  const WorksheetImagePicker({
    super.key,
    required this.image,
    required this.onPick,
    this.label = 'Worksheet image',
  });

  @override
  Widget build(BuildContext context) {
    if (image == null) {
      return AppCard(
        child: Column(
          children: [
            const Icon(Icons.add_photo_alternate_outlined,
                size: 40, color: AppColors.textFaint),
            const SizedBox(height: 10),
            Text(label, style: AppText.subtitle),
            const SizedBox(height: 4),
            const Text(
              'Choose a photo from your gallery to get started.',
              textAlign: TextAlign.center,
              style: AppText.hint,
            ),
            const SizedBox(height: 14),
            PrimaryButton(
              label: 'Select Image',
              icon: Icons.photo_library_outlined,
              onPressed: onPick,
            ),
          ],
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              image!,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 10),
          SecondaryButton(
            label: 'Replace Image',
            icon: Icons.sync_alt,
            onPressed: onPick,
          ),
        ],
      ),
    );
  }
}

/// A small analysis-progress strip, shown while Gemini is analysing the
/// worksheet image (Phase 10, step 3 "Analysis progress").
class WorksheetProgressCard extends StatelessWidget {
  final String message;
  const WorksheetProgressCard({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(width: 14),
          Expanded(child: Text(message, style: AppText.body)),
        ],
      ),
    );
  }
}

/// The final prompt view every workflow ends on: the assembled prompt text,
/// the mandatory external-image-tool notice directly above the Copy Prompt
/// button (Phase 9), and the Copy action itself (Phase 10, steps 7-8).
///
/// This app never claims to have generated or edited an image — the notice
/// and the screen around it are careful to say "prompt" throughout.
class WorksheetFinalPromptView extends StatelessWidget {
  final String prompt;

  const WorksheetFinalPromptView({super.key, required this.prompt});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Generated prompt'),
        AppCard(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 320),
            child: SingleChildScrollView(
              child: SelectableText(
                prompt,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.4,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.accentSoft,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, size: 18, color: AppColors.accent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'This app only generates the PROMPT — it does not generate or '
                  'edit the worksheet image. Upload the SAME original image you '
                  'selected here, together with this prompt, into your external '
                  'image-generation tool.',
                  style: AppText.bodySmall.copyWith(color: AppColors.text),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Copy Prompt',
          icon: Icons.copy_all,
          onPressed: () async {
            await Clipboard.setData(ClipboardData(text: prompt));
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('✅ Prompt copied to clipboard')),
              );
            }
          },
        ),
      ],
    );
  }
}

/// Reusable "flagged as unclear" list — shown for both Workflow 1 and
/// Workflow 2 so uncertainty is surfaced instead of silently guessed
/// (Phase 5/6/11).
class WorksheetUnclearNotesCard extends StatelessWidget {
  final List<String> notes;
  const WorksheetUnclearNotesCard({super.key, required this.notes});

  @override
  Widget build(BuildContext context) {
    if (notes.isEmpty) return const SizedBox.shrink();
    return AppCard(
      colour: AppColors.accentSoft,
      borderColour: AppColors.accent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.warning_amber_rounded, size: 18, color: AppColors.warning),
              SizedBox(width: 8),
              Text('Flagged as unclear', style: AppText.subtitle),
            ],
          ),
          const SizedBox(height: 6),
          ...notes.map(
            (n) => Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text('• $n', style: AppText.bodySmall),
            ),
          ),
        ],
      ),
    );
  }
}

/// Maps any error thrown by the analyzer/builder pipeline to a short, useful
/// message (Phase 11) instead of a raw stack trace.
String worksheetErrorMessage(Object error) {
  final text = error.toString();
  // WorksheetImageError / WorksheetAnalysisException already carry a clean
  // user-facing message via toString(); plain Exceptions wrap theirs as
  // "Exception: ...".
  if (text.startsWith('Exception: ')) return text.substring('Exception: '.length);
  return text;
}
