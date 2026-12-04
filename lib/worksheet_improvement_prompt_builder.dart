// ── WorksheetImprovementPromptBuilder ─────────────────────────────────────────
//
// PHASE 7 + PHASE 8 of the Worksheet Prompt Generator.
//
// Builds the final master prompt for the "Improve My Worksheet Idea"
// workflow, AFTER the user has explicitly approved, rejected or edited each
// suggestion. This builder never runs on un-reviewed suggestions — the
// calling screen is responsible for gating that (Phase 7: "it must not
// silently apply them... only after explicit user approval").

import 'worksheet_image_analyzer.dart';
import 'worksheet_master_theme.dart';

class WorksheetImprovementPromptBuilder {
  WorksheetImprovementPromptBuilder._();

  static const String _workflowInstructions = '''
WORKFLOW: IMPROVE MY WORKSHEET IDEA

Use the uploaded worksheet inspiration screenshot (attached separately when
you paste this prompt into your image-generation tool) as the starting
content reference. Build a NEW worksheet that keeps the approved original
content below and applies the approved improvements below, using the
permanent "Fun Learning With Palak" brand theme throughout.''';

  /// Builds the final master prompt. Only suggestions with `accepted ==
  /// true` are included, using each suggestion's (possibly user-edited)
  /// `editedText`. [customInstructions] is free text the user added on the
  /// approval screen.
  static String build(
    WorksheetImageAnalysis analysis, {
    required List<WorksheetSuggestion> approvedSuggestions,
    String customInstructions = '',
  }) {
    final b = StringBuffer(analysis.toPromptBlock());
    b.writeln();
    b.writeln();

    if (approvedSuggestions.isEmpty) {
      b.writeln('APPROVED IMPROVEMENTS: none — recreate the original content '
          'as analysed above with only the permanent brand theme applied.');
    } else {
      b.writeln('APPROVED IMPROVEMENTS (apply these; ignore anything the '
          'user rejected):');
      for (final s in approvedSuggestions) {
        b.writeln('  - [${s.category}] ${s.editedText}');
      }
    }

    if (customInstructions.trim().isNotEmpty) {
      b.writeln();
      b.writeln('ADDITIONAL USER INSTRUCTIONS:');
      b.writeln(customInstructions.trim());
    }

    return WorksheetMasterTheme.assemble(
      topic: analysis.topic.isEmpty ? '[Topic]' : analysis.topic,
      title: analysis.title.isEmpty ? '[Title]' : analysis.title,
      activityNames: analysis.activityNames,
      workflowSpecificInstructions: _workflowInstructions,
      analysedWorksheetContent: b.toString().trim(),
      extraAccuracyRules:
          '- Only the improvements explicitly approved by the user above may '
          'change the original worksheet idea. Anything not listed as an '
          'approved improvement must match the analysed original content.',
    );
  }
}
