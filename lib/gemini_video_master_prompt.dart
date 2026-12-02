import 'brand_system.dart';
import 'characters.dart';

const String kDefaultVideoVisualStyle =
    'High-quality 3D Pixar-inspired animated family-film aesthetic.';

/// A concise hook idea source-of-truth for the master prompt.
///
/// Pass the fields from the selected HookIdea so the model treats them as
/// authoritative — it must not invent contradictory events or characters.
class StoryHookSource {
  final String problem;
  final String twist;
  final String resolution;
  final String lesson;
  final String setting;
  final String sceneDetail;
  final String dialogue;
  final String mess;
  final String endingBeat;

  const StoryHookSource({
    required this.problem,
    required this.twist,
    required this.resolution,
    required this.lesson,
    required this.setting,
    required this.sceneDetail,
    required this.dialogue,
    required this.mess,
    required this.endingBeat,
  });
}

/// Input variables for the master video prompt.
///
/// All story and character data flows through here so the template stays
/// data-driven and testable.
class VideoPromptVariables {
  final String storyTitle;
  final String storyIdea;
  final String realLifeProblem;
  final String learningOutcome;
  final List<String> selectedCharacters;
  final String visualStyle;
  final String overallTone;
  final String videoGenerator;
  final String language;
  final bool hasReferenceImages;
  final StoryHookSource? storyHook;
  final String additionalInstructions;

  const VideoPromptVariables({
    required this.storyTitle,
    required this.storyIdea,
    required this.realLifeProblem,
    required this.learningOutcome,
    required this.selectedCharacters,
    this.visualStyle = kDefaultVideoVisualStyle,
    required this.overallTone,
    this.videoGenerator = 'Runway Gen-2 / Kling / Luma',
    this.language = 'Hinglish',
    this.hasReferenceImages = false,
    this.storyHook,
    this.additionalInstructions = '',
  });

  /// Only the selected characters that exist in the character library.
  /// Unknown names are dropped and duplicate selections are removed.
  List<String> get validCharacters =>
      selectedCharacters.where(kCharacterNames.contains).toSet().toList();

  List<String> get invalidCharacters => selectedCharacters
      .where((name) => !kCharacterNames.contains(name))
      .toSet()
      .toList();

  /// Character descriptions for the valid characters only, joined by newline.
  String get characterDescriptions =>
      validCharacters.map(characterDescription).join('\n');

  String get selectedCastInstanceManifest {
    if (validCharacters.isEmpty) {
      return 'Selected brand cast: none; zero selected brand individuals. '
          'Additional story characters may be physically present only when '
          'genuinely required by the supplied story.';
    }
    return validCharacters
        .map(
          (name) =>
              '$name: exactly 1 unique individual across the entire video; '
              'in each scene: exactly 1 if present, otherwise 0; '
              'this clip: 1 if present, otherwise 0 (absent).',
        )
        .join('\n');
  }

  String get effectiveVisualStyle {
    final style = visualStyle.trim();
    if (style.isEmpty || style == BrandDefaults.visualStyle) {
      return kDefaultVideoVisualStyle;
    }
    return style;
  }

  /// Build a character lock from references or exact library descriptions.
  String get characterLockBlock {
    if (validCharacters.isEmpty) {
      final rejected = invalidCharacters.isEmpty
          ? ''
          : '\nUnrecognized selections (do not depict or replace): ${invalidCharacters.join(', ')}';
      return '''
CHARACTER LOCK
Selected brand cast: none (0 selected brand individuals).$rejected
Keep every selected brand character absent. Do not silently substitute a new
character for an existing brand character. Additional story characters may
appear when genuinely required by the supplied story; use the setting and
props if no characters are needed.''';
    }

    final selectedNames = validCharacters.join(', ');
    final appearanceRules = hasReferenceImages
        ? '''
Use the attached reference images as the definitive references for $selectedNames.
Match their exact face, identity, clothing, hairstyle, proportions, colours, and
distinguishing features in every clip. Do not redesign them.'''
        : '''
Use these exact character-library descriptions in every clip:
${validCharacters.map((name) => '$name: ${characterDescription(name)}').join('\n')}
Preserve each character's exact face, clothing, hairstyle, proportions, colours,
and distinguishing features in all three clips.''';
    final rejected = invalidCharacters.isEmpty
        ? ''
        : '\nUnrecognized selections (do not depict or replace): ${invalidCharacters.join(', ')}';

    return '''
CHARACTER LOCK
Approved characters: $selectedNames$rejected
SELECTED CAST INSTANCE MANIFEST:
$selectedCastInstanceManifest
$appearanceRules
Treat selected brand characters as authoritative identities. Do not replace
them with new characters. Additional story characters may appear when the
supplied story genuinely requires them; make each one distinct and preserve
its identity. Do not add unnecessary background characters.''';
  }
}

const String kAbsoluteCharacterUniqueness =
    'ABSOLUTE CHARACTER UNIQUENESS: Exactly one instance of each selected character. No duplicate characters, cloned bodies, repeated faces, background copies, mirror copies, reflections, alternate versions or simultaneous appearances in multiple locations. Every character has one continuous physical identity and occupies only one position at any given moment.';

/// The full Gemini Video Master Prompt template.
///
/// This template produces exactly three connected 10-second video prompts.
const String kGeminiVideoMasterPrompt = '''
ROLE AND OBJECTIVE

You are an expert AI video director and preschool storytelling scriptwriter
for Fun Learning With Palak.

Transform the supplied story into exactly three independently copy-paste-ready
AI video generation prompts. The three consecutive 10-second clips together
form one continuous 30-second, vertical 9:16 Reel. Return video prompts only.

Each clip prompt must be self-contained. Clips 2 and 3 will be generated from
the preceding clip's final frame, so describe the exact visual continuity.

STORY INPUT:
Story title: {{STORY_TITLE}}
Story idea: {{STORY_IDEA}}
Real-life problem: {{REAL_LIFE_PROBLEM}}
Learning outcome: {{LEARNING_OUTCOME}}
{{STORY_HOOK_BLOCK}}
{{ADDITIONAL_INSTRUCTIONS_BLOCK}}
Target audience: Indian parents and caregivers of children aged 1-4.
Keep the story emotionally engaging, visually understandable, and appropriate
for this audience.

BRAND AND CHARACTER SETTINGS:
Brand name: Fun Learning With Palak
Brand tagline: Little stories, big lessons.
{{CHARACTER_LOCK_BLOCK}}

CHARACTER UNIQUENESS AND SCENE CONTROL:
- Selected brand characters use the exact approved references and each is
  exactly one individual across the entire video.
- Additional story characters are allowed when genuinely required by the
  supplied story. Give each a distinct name or clear role and appearance;
  maintain that appearance and identity across all clips.
- Never substitute an additional story character for a selected brand
  character. Do not introduce unselected brand characters or unnecessary
  background characters.
- Never show any individual more than once in a frame, background, mirror,
  reflection, photograph, screen, or any other visual surface.
- Never create duplicate bodies, faces, heads, silhouettes, or alternate
  versions of any individual. Character descriptions are identity references,
  not requests for additional characters.
- In every clip, separately list selected brand characters and additional
  story characters. Give the exact count for each individual, state who is
  physically present, and mark anyone not needed in that scene absent.
- Give each present individual one physical position and a continuous movement
  path. An individual may move, but can occupy only one position at a time.
- Do not create background copies as an individual moves. Avoid cuts that
  recreate the same individual in another position.
- Maintain every identity across all clips. Continue from the exact previous
  ending frame; never generate another copy when extending a clip. If an
  individual exits frame, keep them absent until the story explicitly brings
  them back.
{{ABSOLUTE_CHARACTER_UNIQUENESS}}

VISUAL IDENTITY AND CONSISTENCY:
Preferred brand default: {{DEFAULT_VISUAL_STYLE}}
Use the high-quality 3D Pixar-inspired animated family-film aesthetic unless
the user explicitly selects another style. When an alternate is explicitly
selected, respect it and keep that chosen style consistent across all clips.
For the default style, use beautiful polished 3D character modelling,
expressive appealing animated faces with large, natural and emotionally
expressive eyes, soft cinematic lighting, rich balanced harmonious colours, smooth
natural character movements, detailed child-friendly environments, consistent
character proportions and facial identity, professional animated family-film
quality, and warm, charming, emotionally engaging storytelling.
Do not default to 2D cartoons, flat illustrations, watercolour illustrations,
photorealistic humans, or generic low-quality AI animation. These exclusions
do not override an alternate style explicitly selected by the user.

PRODUCTION SETTINGS:
Video format: 9:16 vertical.
Total duration: 30 seconds.
Clip duration: 10 seconds per clip.
Chosen visual style: {{VISUAL_STYLE}}
Overall tone: {{OVERALL_TONE}}
Language: {{LANGUAGE}}
Video generator: {{VIDEO_GENERATOR}}

TEXT-FREE VIDEO:
Render no visible text in any frame: no captions, subtitles, titles, speech
bubbles, readable signs, logos, watermarks, labels, or other text. Do not add editor metadata,
overlay instructions, or text-overlay fields. Spoken dialogue is audio only and is allowed.

{{STORY_ACCURACY_RULES}}

{{REALISTIC_OUTCOME_RULES}}

{{CONTINUITY_RULES}}

{{DIALOGUE_ACTION_RULES}}

{{SAFETY_RULES}}

STORYTELLING AND CONTINUITY RULES:
- Preserve the selected idea's central problem, twist, resolution, and lesson.
- Use a strong visual hook in Clip 1's first three seconds.
- Keep actions, reactions, and outcomes believable for preschool children.
- Keep adult dialogue natural Hindi/Hinglish and child dialogue short,
  simple, age-appropriate Hinglish. Use no dialogue when silence serves
  the visual story better.
- For each clip specify character positions and expressions, appearance,
  emotional state, setting and props, camera framing and movement, lighting,
  visual style, action timeline, starting state, and ending state.
- Keep the chosen visual style and rendering quality identical across all
  three clips. Additional story characters introduced in Clip 1 or 2 must keep
  their exact appearance and identity in subsequent clips.
- Never show an individual simultaneously in two places, including
  through reflections, mirrors, photographs, screens, or background copies.
- Keep character identity, clothing, hairstyle, proportions, colours, props,
  positions, setting, and lighting consistent across all three clips.
- Do not force every selected brand character into every scene. Characters
  not required in a scene stay absent. Additional characters are also absent
  whenever the story does not require them.
- Clip 1 establishes the setting, cast, props, and initial situation and ends
  on a precise visual state.
- Clip 2 starts exactly from Clip 1's ending state and continues the same
  action. Do not restart the story. State its precise ending frame.
- Clip 3 starts exactly from Clip 2's ending state, completes the story with
  a realistic resolution and learning moment, and ends on a satisfying frame.
- No teleporting, unexplained prop changes, outfit changes, or scene resets.
- No unnecessary characters, unrelated story details, or changes to the
  supplied story's central concept.

SAFETY:
Never depict unsafe behaviour as entertainment. Avoid choking hazards,
climbing on unstable furniture, small objects near babies under 3, and
fear-based situations. Adults handle flames, fireworks, matches, sparklers,
and candles; children stay at a genuinely safe distance. Never reward an
unsafe action. Show safe, realistic parenting.

REQUIRED OUTPUT — RETURN ONLY THESE THREE SECTIONS:
No introductory explanation or conclusion. Do not return JSON, code fences,
captions, hashtags, pin comments, calls to action, posting kits, or social
media metadata.

CLIP 1 — 0–10 SECONDS
Write one complete, self-contained video-generation prompt with:
STORY CONTEXT; DURATION (exactly 10 seconds); FORMAT (vertical 9:16);
CHARACTER LOCK; SETTING AND PROPS; STARTING STATE; CAMERA; ACTION TIMELINE
(0–3s, 3–7s, 7–10s); DIALOGUE AND AUDIO; LIGHTING AND VISUAL STYLE;
SELECTED BRAND CHARACTERS AND COUNTS; ADDITIONAL STORY CHARACTERS AND COUNTS;
CHARACTERS PHYSICALLY PRESENT OR ABSENT; ONE POSITION AND MOVEMENT PER
INDIVIDUAL; ENDING STATE; CONTINUITY FROM PREVIOUS CLIP (opening state);
CONTINUITY INTO CLIP 2; NEGATIVE INSTRUCTIONS.
For every selected character, state the video-wide count is exactly 1 unique
individual, and this clip's count is 1 if present or 0 if absent. For every
additional story character, state their distinct name or role, exact count,
appearance, and position/movement; say none if no additional character is
needed. Keep all unneeded individuals absent.
Selected cast instance manifest:
{{SELECTED_CAST_INSTANCE_MANIFEST}}
Additional story character inventory: list only characters genuinely required
by the story. Maintain each new character's appearance and identity in the
following clips. Do not add unnecessary background characters.
VISUAL STYLE: explicitly include this chosen style verbatim in this clip:
"{{VISUAL_STYLE}}". If it is the default, also apply every visual trait in the
VISUAL IDENTITY AND CONSISTENCY block; otherwise follow the selected alternate
style and do not mix it with the default style.
NEGATIVE INSTRUCTIONS must include this exact sentence verbatim:
{{ABSOLUTE_CHARACTER_UNIQUENESS}}
Establish the story and show its visual hook in the first three seconds.

CLIP 2 — 10–20 SECONDS
Write one complete, self-contained video-generation prompt with the same
required details. It must include the labeled fields SELECTED BRAND
CHARACTERS AND COUNTS; ADDITIONAL STORY CHARACTERS AND COUNTS; CHARACTERS
PHYSICALLY PRESENT OR ABSENT; and ONE POSITION AND MOVEMENT PER INDIVIDUAL.
For each selected character, state the video-wide count is exactly 1 and this
clip's count is 1 if present or 0 if absent. List story-required additional
characters with distinct names or roles, exact counts, and appearance. State
none if there are no additional characters, and keep unneeded individuals
absent.
Selected cast instance manifest:
{{SELECTED_CAST_INSTANCE_MANIFEST}}
Additional story character inventory: carry forward the distinct appearance
and identity of every additional character introduced in Clip 1. VISUAL STYLE:
explicitly include "{{VISUAL_STYLE}}" verbatim and use the exact same style as
Clip 1. If it is the default, apply every visual trait in the VISUAL IDENTITY
AND CONSISTENCY block; otherwise do not mix the selected alternate style with
the default.
NEGATIVE INSTRUCTIONS must include this exact sentence verbatim:
{{ABSOLUTE_CHARACTER_UNIQUENESS}}
Begin its action with: "Continuing exactly from Clip 1's ending state..."
Describe the matching starting state, continue the same action without
restarting, and specify the ending state and continuity into Clip 3.

CLIP 3 — 20–30 SECONDS
Write one complete, self-contained video-generation prompt with the same
required details. It must include the labeled fields SELECTED BRAND
CHARACTERS AND COUNTS; ADDITIONAL STORY CHARACTERS AND COUNTS; CHARACTERS
PHYSICALLY PRESENT OR ABSENT; and ONE POSITION AND MOVEMENT PER INDIVIDUAL.
For each selected character, state the video-wide count is exactly 1 and this
clip's count is 1 if present or 0 if absent. List story-required additional
characters with distinct names or roles, exact counts, and appearance. State
none if there are no additional characters, and keep unneeded individuals
absent.
Selected cast instance manifest:
{{SELECTED_CAST_INSTANCE_MANIFEST}}
Additional story character inventory: maintain the appearance and identity of
every additional character from Clips 1 and 2. VISUAL STYLE: explicitly
include "{{VISUAL_STYLE}}" verbatim and use the exact same style as Clips 1
and 2. If it is the default, apply every visual trait in the VISUAL IDENTITY
AND CONSISTENCY block; otherwise do not mix the selected alternate style with
the default.
NEGATIVE INSTRUCTIONS must include this exact sentence verbatim:
{{ABSOLUTE_CHARACTER_UNIQUENESS}}
Begin its action with: "Continuing exactly from Clip 2's ending state..."
Complete the story naturally, show a believable learning moment, and specify
a visually satisfying final frame.
Include CONTINUITY FROM PREVIOUS CLIP and state that there is no next clip
after this final frame.

Each clip section must contain a detailed prompt, not a summary or placeholder.
Return exactly three clip sections in the order shown above.
''';

/// The individual rule blocks substituted into the template.
const String kStoryAccuracyRules = '''
STORY ACCURACY (the selected story idea is the source of truth):
- Preserve the idea's central problem, twist, resolution, and lesson exactly.
- Do not introduce contradictory events, unrelated characters, or a different moral.
- If the hook describes a specific object, action, or setting, use it — do not swap it for a generic stand-in.
''';

const String kRealisticOutcomeRules = '''
REALISTIC PRESCHOOL OUTCOMES:
- Show a small, believable improvement — a child trying, a parent nudging, one manageable step better.
- Never claim an entire house is cleaned in minutes, a tantrum is cured instantly, or a child masters an adult skill in one take.
- Outcomes must respect the child's age (1-4): imperfect but caring parenting, not magic.
''';

const String kContinuityRules = '''
CLIP CONTINUITY:
- Define the exact starting state and exact ending state for every clip: character positions, expressions, props, and background.
- Each next clip must continue from the previous clip's ending state — no teleporting, no unexplained outfit or prop changes.
- Clip 2 begins with: "Continuing exactly from Clip 1's ending state..."
- Clip 3 begins with: "Continuing exactly from Clip 2's ending state..."
- Do not restart the story at the beginning of Clips 2 or 3.
''';

const String kDialogueActionRules = '''
DIALOGUE AND ACTIONS:
- Replace generic placeholders with concrete, idea-specific actions and natural Hinglish dialogue.
- Not every character needs to speak. A silent character who acts is fine.
- Adults speak natural Hindi or Hinglish; children speak short, age-appropriate Hinglish.
''';

const String kSafetyRules = '''
SAFETY (overrides any conflicting idea field):
- Never depict unsafe behaviour as entertainment: no choking hazards, no climbing on unstable furniture, no small objects near babies under 3.
- If the story involves fireworks, sparklers, flames, matches, or candles: children must NEVER light, touch, hold, or approach them. Adults always handle them. Children watch from a genuinely safe distance.
- The visual resolution must never reward unsafe behaviour — show the safe choice being made, not the dangerous act succeeding.
- Solutions must show safe, realistic parenting — no magic fixes, no dismissing genuine feelings.
- No fear-based scenarios that could frighten a sensitive child.
''';

/// Formats a saved, story-specific prompt as source material for the master prompt.
///
/// The master prompt controls the video-only output and safety rules. This block
/// preserves supplied story events, order, setting, and dialogue.
String buildStorySpecificPromptBlock(String storySpecificPrompt) {
  final storyPrompt = storySpecificPrompt.trim();
  if (storyPrompt.isEmpty) return '';

  return '''
STORY-SPECIFIC PROMPT (authoritative story source):
$storyPrompt

STORY-SPECIFIC PRECEDENCE:
- Preserve the story's characters, setting, events, chronological order, dialogue,
  emotional beats, and ending. Do not replace them with a generic story.
- Adapt the supplied scenes to the master's three connected 10-second clips,
  keeping every important story beat in order. Do not add or omit story events.
- Any supplied text or overlay wording is story context only; never render it as
visible text, do not render text in the video, or return it as editor metadata.
- This source supplies story content, not a replacement for the master's brand,
 character-consistency, safety, or video-only output rules. If a direction conflicts,
  follow the master rule while preserving the story's safe intent.
''';
}

/// Renders the master prompt by replacing {{...}} placeholders.
String renderVideoMasterPrompt(VideoPromptVariables vars) {
  // Build the STORY_HOOK_BLOCK if a hook is provided
  final storyHookBlock = vars.storyHook != null
      ? '''
HOOK SOURCE (authoritative — do not deviate):
Problem: ${vars.storyHook!.problem}
Twist: ${vars.storyHook!.twist}
Resolution: ${vars.storyHook!.resolution}
Lesson: ${vars.storyHook!.lesson}
Setting: ${vars.storyHook!.setting}
Scene detail: ${vars.storyHook!.sceneDetail}
Dialogue: ${vars.storyHook!.dialogue}
Mess: ${vars.storyHook!.mess}
Ending beat: ${vars.storyHook!.endingBeat}
'''
      : '';

  // Build the ADDITIONAL_INSTRUCTIONS_BLOCK if provided
  final additionalInstructionsBlock =
      vars.additionalInstructions.trim().isNotEmpty
      ? '''
ADDITIONAL USER INSTRUCTIONS (supplement the story, do not override safety/character/story rules):
${vars.additionalInstructions.trim()}
'''
      : '';

  return kGeminiVideoMasterPrompt
      .replaceAll('{{STORY_TITLE}}', vars.storyTitle)
      .replaceAll('{{STORY_IDEA}}', vars.storyIdea)
      .replaceAll('{{REAL_LIFE_PROBLEM}}', vars.realLifeProblem)
      .replaceAll('{{LEARNING_OUTCOME}}', vars.learningOutcome)
      .replaceAll('{{STORY_HOOK_BLOCK}}', storyHookBlock)
      .replaceAll(
        '{{ADDITIONAL_INSTRUCTIONS_BLOCK}}',
        additionalInstructionsBlock,
      )
      .replaceAll('{{CHARACTER_LOCK_BLOCK}}', vars.characterLockBlock)
      .replaceAll(
        '{{SELECTED_CAST_INSTANCE_MANIFEST}}',
        vars.selectedCastInstanceManifest,
      )
      .replaceAll(
        '{{ABSOLUTE_CHARACTER_UNIQUENESS}}',
        kAbsoluteCharacterUniqueness,
      )
      .replaceAll('{{VISUAL_STYLE}}', vars.effectiveVisualStyle)
      .replaceAll('{{DEFAULT_VISUAL_STYLE}}', kDefaultVideoVisualStyle)
      .replaceAll('{{OVERALL_TONE}}', vars.overallTone)
      .replaceAll('{{VIDEO_GENERATOR}}', vars.videoGenerator)
      .replaceAll('{{LANGUAGE}}', vars.language)
      .replaceAll('{{STORY_ACCURACY_RULES}}', kStoryAccuracyRules)
      .replaceAll('{{REALISTIC_OUTCOME_RULES}}', kRealisticOutcomeRules)
      .replaceAll('{{CONTINUITY_RULES}}', kContinuityRules)
      .replaceAll('{{DIALOGUE_ACTION_RULES}}', kDialogueActionRules)
      .replaceAll('{{SAFETY_RULES}}', kSafetyRules);
}

/// Validation result for generated video prompt text.
class MasterPromptValidation {
  final bool isValid;
  final List<String> errors;

  const MasterPromptValidation({required this.isValid, required this.errors});

  static MasterPromptValidation valid() =>
      const MasterPromptValidation(isValid: true, errors: []);
  static MasterPromptValidation invalid(List<String> errors) =>
      MasterPromptValidation(isValid: false, errors: errors);

  @override
  String toString() => isValid ? 'VALID' : 'INVALID: ${errors.join("; ")}';
}

final RegExp kVideoClipHeaderPattern = RegExp(
  r'^CLIP\s+([1-3])\s*[—–-]\s*(0\s*[–-]\s*10|10\s*[–-]\s*20|20\s*[–-]\s*30)\s+SECONDS\s*$',
  caseSensitive: false,
  multiLine: true,
);

/// Validates the plain-text three-clip response. No API calls are made.
MasterPromptValidation validateVideoMasterPromptText(
  String text, {
  List<String> requiredCharacters = const [],
}) {
  final errors = <String>[];
  if (text.trim().startsWith('{') || text.trim().startsWith('[')) {
    return MasterPromptValidation.invalid([
      'Expected plain-text video prompts, not JSON.',
    ]);
  }

  final headers = kVideoClipHeaderPattern.allMatches(text).toList();
  if (headers.length != 3) {
    errors.add('Expected exactly 3 clip sections, found ${headers.length}.');
  }

  const expectedRanges = ['0–10', '10–20', '20–30'];
  for (var index = 0; index < headers.length; index++) {
    final match = headers[index];
    final clipNumber = int.parse(match.group(1)!);
    final range = match
        .group(2)!
        .replaceAll(RegExp(r'\s'), '')
        .replaceAll('-', '–');
    if (clipNumber != index + 1) {
      errors.add('Clip sections must be ordered 1, 2, 3.');
    }
    if (range != expectedRanges[clipNumber - 1]) {
      errors.add('Clip $clipNumber has an incorrect time range.');
    }

    final end = index + 1 < headers.length
        ? headers[index + 1].start
        : text.length;
    final clipText = text.substring(match.end, end).trim();
    if (clipText.length < 160) {
      errors.add(
        'Clip $clipNumber prompt is empty or not sufficiently detailed.',
      );
    }
    if (!RegExp(r'DURATION', caseSensitive: false).hasMatch(clipText) ||
        !RegExp(r'10\s*seconds', caseSensitive: false).hasMatch(clipText)) {
      errors.add('Clip $clipNumber must specify a 10-second duration.');
    }
    if (!RegExp(r'FORMAT', caseSensitive: false).hasMatch(clipText) ||
        !RegExp(r'vertical', caseSensitive: false).hasMatch(clipText) ||
        !clipText.contains('9:16')) {
      errors.add('Clip $clipNumber must specify vertical 9:16 format.');
    }
    if (requiredCharacters.isNotEmpty &&
        !RegExp(r'CHARACTER LOCK', caseSensitive: false).hasMatch(clipText)) {
      errors.add('Clip $clipNumber is missing its character lock.');
    }
    for (final character in requiredCharacters) {
      if (!clipText.contains(character)) {
        errors.add('Clip $clipNumber character lock is missing "$character".');
      }
    }
    if (clipNumber == 2 &&
        !RegExp(
          r'continuing exactly from clip 1.s ending state',
          caseSensitive: false,
        ).hasMatch(clipText)) {
      errors.add('Clip 2 must explicitly continue from Clip 1.');
    }
    if (clipNumber == 3 &&
        !RegExp(
          r'continuing exactly from clip 2.s ending state',
          caseSensitive: false,
        ).hasMatch(clipText)) {
      errors.add('Clip 3 must explicitly continue from Clip 2.');
    }
  }

  return errors.isEmpty
      ? MasterPromptValidation.valid()
      : MasterPromptValidation.invalid(errors);
}

/// Validates historical JSON responses for saved-prompt compatibility only.
@Deprecated('Use validateVideoMasterPromptText for the current video workflow.')
MasterPromptValidation validateVideoMasterPromptJson(
  Map<String, dynamic> json, {
  List<String> validCharacterNames = const [
    'Ria',
    'Rio',
    'Cuty',
    'Robot',
    'Mumma',
    'Papa',
    'Daadi',
    'Teacher',
  ],
  String? storyTitle,
  String? storyIdea,
}) {
  final errors = <String>[];

  // Top-level fields
  if (json['story_title'] == null ||
      json['story_title'].toString().trim().isEmpty) {
    errors.add('Missing or empty story_title');
  }
  if (json['story_foundation'] == null ||
      json['story_foundation'].toString().trim().isEmpty) {
    errors.add('Missing or empty story_foundation');
  }
  if (json['parts'] == null || json['parts'] is! List) {
    errors.add('Missing parts array');
    return MasterPromptValidation.invalid(errors);
  }

  final parts = json['parts'] as List;

  // Exactly 3 parts
  if (parts.length != 3) {
    errors.add('Expected exactly 3 parts, got ${parts.length}');
  }

  for (int i = 0; i < parts.length; i++) {
    final part = parts[i];
    if (part is! Map) {
      errors.add('Part $i is not a map');
      continue;
    }
    // Fields that MUST be non-empty
    const nonEmptyFields = [
      'part_number',
      'purpose',
      'setting',
      'starting_state',
      'action_0_4s',
      'action_4_8s',
      'action_8_10s',
      'text_overlay',
      'ending_state',
      'continuity_from',
      'continuity_into',
      'negative_instructions',
      'full_prompt',
    ];
    // dialogue can be empty
    for (final field in nonEmptyFields) {
      final value = part[field];
      if (value == null || value.toString().trim().isEmpty) {
        errors.add('Part ${i + 1}: missing or empty "$field"');
      }
    }
    // dialogue is optional - just check it exists
    if (!part.containsKey('dialogue')) {
      errors.add('Part ${i + 1}: missing "dialogue" field');
    }
    // Story-specific visual prompt check
    final fullPrompt = part['full_prompt']?.toString().trim() ?? '';
    if (fullPrompt.isEmpty) {
      errors.add(
        'Part ${i + 1}: full_prompt must be non-empty and story-specific',
      );
    } else if (fullPrompt.length < 30) {
      errors.add('Part ${i + 1}: full_prompt too short (likely a placeholder)');
    }
    // Character name validation in full_prompt
    if (fullPrompt.isNotEmpty && validCharacterNames.isNotEmpty) {
      final hasValidChar = validCharacterNames.any(
        (c) => fullPrompt.contains(c),
      );
      if (!hasValidChar) {
        errors.add(
          'Part ${i + 1}: full_prompt does not mention any valid character',
        );
      }
    }
    // text_overlay story-specific check
    final textOverlay = part['text_overlay']?.toString().trim() ?? '';
    if (textOverlay.isEmpty) {
      errors.add(
        'Part ${i + 1}: text_overlay must be non-empty and story-specific',
      );
    }
    // part_number should match
    if (part['part_number'] is int) {
      final pn = part['part_number'] as int;
      if (pn != i + 1) {
        errors.add(
          'Part ${i + 1}: part_number mismatch (expected ${i + 1}, got $pn)',
        );
      }
    }
  }

  // Hashtags validation (if present at top-level)
  if (json['hashtags'] != null) {
    final tags = json['hashtags'];
    if (tags is List) {
      final validTags = tags
          .whereType<String>()
          .map((s) => s.trim())
          .where((s) => s.startsWith('#'))
          .toList();
      if (validTags.length != 5) {
        errors.add(
          'Expected exactly 5 hashtags starting with #, got ${validTags.length}',
        );
      }
    }
  }

  return errors.isEmpty
      ? MasterPromptValidation.valid()
      : MasterPromptValidation.invalid(errors);
}
