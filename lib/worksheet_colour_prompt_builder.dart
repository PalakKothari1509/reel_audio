// ── WorksheetColourPromptBuilder ──────────────────────────────────────────────
//
// PHASE 5 + PHASE 8 of the Worksheet Prompt Generator.
//
// Builds the final prompt for the "Colour My Worksheet" workflow: transform an
// existing black-and-white worksheet into the permanent colourful brand style
// while preserving its original content exactly. Calls
// [WorksheetMasterTheme.assemble] rather than re-stating the permanent theme,
// so the brand identity lives in exactly one place (Phase 8).

import 'worksheet_image_analyzer.dart';
import 'worksheet_master_theme.dart';

class WorksheetColourPromptBuilder {
  WorksheetColourPromptBuilder._();

  static const String _workflowInstructions = '''
WORKFLOW: COLOUR MY WORKSHEET

Use the uploaded original worksheet image (attached separately when you paste
this prompt into your image-generation tool) as the exact visual and content
reference.

Allowed:
- Colour the existing illustrations with suitable pastel colours.
- Add the permanent rainbow border.
- Add the permanent header and branding.
- Add Ria and Rio in the designated decorative areas.
- Add the permanent footer.
- Improve colour balance without altering the content.

Not allowed:
- Do not rewrite instructions.
- Do not change questions.
- Do not change letters or numbers.
- Do not add activities.
- Do not remove activities.
- Do not change activity order.
- Do not change the learning objective.
- Do not replace original illustrations with unrelated objects.

PRESERVE ORIGINAL WORKSHEET CONTENT EXACTLY. ONLY APPLY COLOUR AND THE
PERMANENT FUN LEARNING WITH PALAK BRAND THEME.''';

  /// Builds the complete image-editing prompt for this workflow. [analysis]
  /// is the structured result of analysing the uploaded original worksheet.
  static String build(WorksheetImageAnalysis analysis) {
    var content = analysis.toPromptBlock();
    if (analysis.unclearNotes.isNotEmpty) {
      content =
          '$content\n\nNOTE: parts of the original worksheet were unclear to '
          'the analyser (see "FLAGGED AS UNCLEAR" above) — do not guess at '
          'those parts; keep them as close to the original as possible.';
    }

    return WorksheetMasterTheme.assemble(
      topic: analysis.topic.isEmpty ? '[Topic]' : analysis.topic,
      title: analysis.title.isEmpty ? '[Title]' : analysis.title,
      activityNames: analysis.activityNames,
      workflowSpecificInstructions: _workflowInstructions,
      analysedWorksheetContent: content,
      extraAccuracyRules:
          '- This is a COLOURING pass only: the original worksheet\'s text, '
          'questions, letters, numbers, activity count, activity order and '
          'learning objective must remain byte-for-byte identical in meaning '
          'to what was analysed above.',
    );
  }
}
