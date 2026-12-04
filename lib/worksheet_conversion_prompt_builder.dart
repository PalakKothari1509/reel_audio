// ── WorksheetConversionPromptBuilder ──────────────────────────────────────────
//
// PHASE 6 + PHASE 8 of the Worksheet Prompt Generator.
//
// Builds the final prompt for the "Convert My Worksheet" workflow: recreate a
// photographed, manually prepared worksheet as a professionally styled,
// permanently branded worksheet. Calls [WorksheetMasterTheme.assemble] rather
// than re-stating the permanent theme (Phase 8).

import 'worksheet_image_analyzer.dart';
import 'worksheet_master_theme.dart';

class WorksheetConversionPromptBuilder {
  WorksheetConversionPromptBuilder._();

  static const String _workflowInstructions = '''
WORKFLOW: CONVERT MY WORKSHEET

Use the uploaded photograph of the original, manually prepared worksheet
(attached separately when you paste this prompt into your image-generation
tool) as a CONTENT reference, and recreate it as a professionally styled
worksheet using the permanent "Fun Learning With Palak" brand theme.

Preserve the educational content:
- Do not invent questions or activities that are not in the analysed content
  below.
- Do not silently correct, rewrite or replace original wording.
- Do not omit readable content.
- Do not change numbers, letters or learning objectives.

You may improve:
- Alignment.
- Spacing.
- Typography.
- Activity-panel layout.
- Illustration presentation.
- Visual organisation.

Apply the permanent WorksheetMasterTheme in full.''';

  /// Builds the complete recreation prompt for this workflow. [analysis] is
  /// the structured result of analysing the uploaded photograph, and
  /// [userCorrections], if provided, are the user's corrections/confirmations
  /// for anything Gemini flagged as unclear (Phase 6: "allow correction
  /// before generating the final prompt").
  static String build(
    WorksheetImageAnalysis analysis, {
    Map<String, String> userCorrections = const {},
  }) {
    var content = analysis.toPromptBlock();

    if (userCorrections.isNotEmpty) {
      final b = StringBuffer(content);
      b.writeln();
      b.writeln();
      b.writeln('USER-CONFIRMED CORRECTIONS to previously unclear text '
          '(these take priority over the flagged notes above):');
      userCorrections.forEach((original, corrected) {
        b.writeln('  - "$original" -> "$corrected"');
      });
      content = b.toString().trim();
    } else if (analysis.unclearNotes.isNotEmpty) {
      content =
          '$content\n\nNOTE: the items above under "FLAGGED AS UNCLEAR" were '
          'not confirmed or corrected by the user — reproduce them exactly as '
          'read rather than guessing or inventing a replacement.';
    }

    return WorksheetMasterTheme.assemble(
      topic: analysis.topic.isEmpty ? '[Topic]' : analysis.topic,
      title: analysis.title.isEmpty ? '[Title]' : analysis.title,
      activityNames: analysis.activityNames,
      workflowSpecificInstructions: _workflowInstructions,
      analysedWorksheetContent: content,
      extraAccuracyRules:
          '- This is a RECREATION pass: the educational content (text, '
          'questions, activities, numbers, letters, learning objective) must '
          'match the analysed content above exactly. Only presentation — '
          'layout, spacing, typography, illustration style and the permanent '
          'brand theme — may change.',
    );
  }
}
