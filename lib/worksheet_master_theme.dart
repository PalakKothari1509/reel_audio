// ── WorksheetMasterTheme ──────────────────────────────────────────────────────
//
// PHASE 4 of the Worksheet Prompt Generator: the single, centralized, permanent
// brand specification for every "Fun Learning With Palak" worksheet prompt.
//
// This is the ONE place the locked page frame, header, Ria/Rio character
// definitions, character placement, hero-area style, activity-panel style and
// footer composition live. Every workflow-specific prompt builder
// (WorksheetColourPromptBuilder, WorksheetConversionPromptBuilder,
// WorksheetImprovementPromptBuilder) calls into [WorksheetMasterTheme.assemble]
// rather than re-typing any of this text, so the permanent brand identity can
// never be duplicated, shortened, paraphrased or accidentally overridden by a
// workflow (BRAND RULE, Phase 4).
//
// This app generates PROMPTS for an external image-generation tool. It never
// claims to generate or edit the worksheet image itself.

class WorksheetMasterTheme {
  WorksheetMasterTheme._();

  static const String brandName = 'Fun Learning With Palak';
  static const String tagline = 'Learning Made Easy';

  // ── PAGE FRAME — LOCKED ──────────────────────────────────────────────────
  static const String pageFrame = '''
PAGE FRAME (locked — every worksheet):
- A4 portrait.
- 300 DPI.
- Full-colour printable worksheet.
- Clean white central area.
- Pastel diagonal rainbow stripes surrounding the page.
- Rounded white inner panel with consistent margins.
- Black clean bold outlines around activity sections.
- Pastel colours and cheerful accents.
- Cute preschool illustration style.
- Child-friendly rounded typography.
- Clear visual hierarchy.''';

  // ── HEADER — LOCKED ──────────────────────────────────────────────────────
  static const String header = '''
HEADER (locked — do not change wording, spelling, placement or colours):
Top centre: "Fun Learning With Palak"
Below it: "Learning Made Easy"
Visual styling:
- Yellow pill for the brand name.
- Pink pill for the tagline.
- Small pink sparkles.''';

  // ── RIA — LOCKED ─────────────────────────────────────────────────────────
  static const String ria = '''
- Cute cartoon preschool girl.
- Brown hair in one high side ponytail.
- Pink bow.
- Pink dress.
- Cute friendly expression.
- Same face, hairstyle, outfit and proportions in every worksheet.''';

  // ── RIO — LOCKED ─────────────────────────────────────────────────────────
  static const String rio = '''
- Cute cartoon preschool boy.
- Brown hair.
- Blue cap with yellow star.
- Blue shirt and blue shorts.
- Cute friendly expression.
- Same face, hairstyle, outfit and proportions in every worksheet.''';

  // ── CHARACTER PLACEMENT — LOCKED ────────────────────────────────────────
  static const String characterPlacement = '''
CHARACTER PLACEMENT (locked):
- Ria: top-left decorative area.
- Rio: top-right / hero-side decorative area.
- Ria: bottom-left footer.
- Rio: bottom-right footer.
Characters must remain inside the decorative margins. They must NEVER overlap
activity instructions, content or important illustrations.''';

  // ── HERO AREA — FIXED STYLE, FLEXIBLE CONTENT ───────────────────────────
  static const String heroArea = '''
HERO AREA (fixed style, flexible content):
- Left: large main letter, number, shape or object for this worksheet's topic.
- Centre: the worksheet title.
- Right: large cute illustration representing the topic.''';

  // ── ACTIVITY SECTIONS — FIXED STYLE, FLEXIBLE CONTENT ───────────────────
  static const String activitySections = '''
ACTIVITY SECTIONS (fixed style, flexible content):
- Rounded rectangular panels.
- Clean black outlines.
- Numbered activity headings.
- Consistent heading typography.
- Clear spacing.
- Large preschool illustrations.
- Enough room for tracing, circling, drawing and writing.
- No overcrowding.
Activity count, type and arrangement may change according to this worksheet's
requirements — but the panel style above never changes.''';

  /// FOOTER — LOCKED COMPOSITION. Only [topic], [title] and [activityNames]
  /// may change; everything else about the footer is fixed.
  static String footer({
    required String topic,
    required String title,
    required List<String> activityNames,
  }) {
    final activityLine = activityNames.isEmpty
        ? '[Activity names]'
        : activityNames.join(' • ');
    return '''
FOOTER (locked composition — only topic, title and activity names change):
- Yellow pill banner.
- Ria on left.
- Rio on right.
- Decorative stars and hearts.
- Centre text, line 1: "What we learn in this worksheet - $topic • $title"
- Centre text, line 2: "$activityLine"''';
  }

  /// PRINT QUALITY REQUIREMENTS — part of the assembled prompt (Phase 8).
  static const String printQualityRequirements = '''
PRINT QUALITY REQUIREMENTS:
- A4 portrait, 300 DPI, full-colour, print-ready output.
- Crisp black outlines that will not blur or smudge when printed.
- No low-resolution, blurry, pixelated or watermarked output.
- Colours must remain within the pastel, cheerful "Fun Learning With Palak"
  palette described in the permanent master theme above.''';

  /// ACCURACY AND VALIDATION RULES — part of the assembled prompt (Phase 8).
  /// Workflow builders may append their own extra rules, but these baseline
  /// rules are always present.
  static const String baseAccuracyAndValidationRules = '''
ACCURACY AND VALIDATION RULES:
- The permanent "Fun Learning With Palak" master theme above (page frame,
  header, Ria, Rio, character placement, hero-area style, activity-section
  style and footer composition) must be followed exactly. Do not shorten,
  omit, paraphrase or replace any part of it.
- Ria and Rio must look exactly as described above in every worksheet —
  same face, hairstyle, outfit and proportions.
- The header text "Fun Learning With Palak" / "Learning Made Easy" and the
  footer composition must be included exactly as specified.
- Do not invent worksheet content that was not supplied in the analysed
  content below. If something was unclear or could not be read, that is
  flagged explicitly rather than guessed.
- This is a prompt for an external image-generation tool. It does not
  generate or edit an image itself.''';

  /// EXTERNAL IMAGE TOOL INSTRUCTIONS — Phase 9. Must appear in every prompt
  /// and be shown in the app near the Copy Prompt button.
  static const String externalImageToolInstructions = '''
EXTERNAL IMAGE TOOL INSTRUCTIONS:
The image you uploaded in this app is a REFERENCE IMAGE for the external
image-generation tool, not an image this app has generated or edited. When
you use this prompt, upload that SAME original image to your external
image-generation tool together with this prompt, and instruct the tool to
use it as its visual reference.''';

  /// The full permanent theme block, header to footer, with the worksheet's
  /// topic/title/activity names substituted into the only placeholders the
  /// brand rule allows to vary.
  static String fullTheme({
    required String topic,
    required String title,
    required List<String> activityNames,
  }) {
    return '''
PERMANENT "FUN LEARNING WITH PALAK" WORKSHEET MASTER THEME
(This section is permanent and must appear in full in every generated
prompt. Do not shorten the character descriptions or omit the header,
border or footer. This permanent theme must never be replaced by
workflow-specific instructions.)

$pageFrame

$header

RIA — character lock (identical in every worksheet):
$ria

RIO — character lock (identical in every worksheet):
$rio

$characterPlacement

$heroArea

$activitySections

${footer(topic: topic, title: title, activityNames: activityNames)}''';
  }

  /// Assembles a complete worksheet prompt in the order mandated by Phase 8:
  ///
  ///   PERMANENT MASTER THEME
  ///   + WORKFLOW-SPECIFIC INSTRUCTIONS
  ///   + ANALYSED WORKSHEET CONTENT
  ///   + PRINT QUALITY REQUIREMENTS
  ///   + ACCURACY AND VALIDATION RULES
  ///
  /// Every workflow builder must call this instead of concatenating the
  /// theme text itself, so the permanent theme is defined in exactly one
  /// place and can never be duplicated or overridden.
  static String assemble({
    required String topic,
    required String title,
    required List<String> activityNames,
    required String workflowSpecificInstructions,
    required String analysedWorksheetContent,
    String extraAccuracyRules = '',
  }) {
    final rules = extraAccuracyRules.trim().isEmpty
        ? baseAccuracyAndValidationRules
        : '$baseAccuracyAndValidationRules\n$extraAccuracyRules';

    return '''
${fullTheme(topic: topic, title: title, activityNames: activityNames)}

WORKFLOW-SPECIFIC INSTRUCTIONS:
$workflowSpecificInstructions

ANALYSED WORKSHEET CONTENT:
$analysedWorksheetContent

$printQualityRequirements

$rules

$externalImageToolInstructions
''';
  }
}
