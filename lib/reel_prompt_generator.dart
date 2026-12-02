import 'brand_system.dart';
import 'characters.dart';
import 'content_ideas.dart';
import 'content_studio_service.dart';
import 'gemini_video_master_prompt.dart';

/// Canonical 30-second, 3-clip Reel prompt generator.
///
/// Single authoritative entry point for the three-connected-clip workflow.
/// Reuses existing brand rules, character library, and master prompt template.
class ReelPromptGenerator {
  ReelPromptGenerator();

  /// Generates the complete master prompt for a 30-second, 3-clip Reel.
  ///
  /// [idea] is the selected HookIdea from the content library.
  /// [selectedCharacters] overrides the idea's defaultCast if provided.
  /// [additionalInstructions] are user-provided additions.
  /// [hasReferenceImages] indicates whether Gemini reference images are attached.
  /// [storyOverride] if provided, replaces the story content from the HookIdea.
  ///   This allows using an edited story from the StoryScreen while preserving
  ///   all other HookIdea metadata (characters, problem, lesson, hooks, etc.).
  ///
  /// Returns the fully rendered prompt string ready for Gemini.
  String generateMasterPrompt({
    required HookIdea idea,
    String? ideaId,
    String? category,
    List<String>? selectedCharacters,
    String additionalInstructions = '',
    bool hasReferenceImages = false,
    String? storyOverride,
  }) {
    final hasContentLibraryContext = ideaId != null || category != null;
    final cast = selectedCharacters ?? idea.defaultCast;

    final effectiveStory = (storyOverride != null && storyOverride.isNotEmpty)
        ? storyOverride
        : (idea.storyDetail.isNotEmpty ? idea.storyDetail : idea.asStoryText());

    final vars = VideoPromptVariables(
      storyTitle: idea.title.isNotEmpty
          ? idea.title
          : idea.cover.isNotEmpty
          ? idea.cover
          : 'Untitled idea',
      storyIdea: effectiveStory,
      realLifeProblem: idea.problem.trim().isEmpty && hasContentLibraryContext
          ? 'Not specified in the selected idea.'
          : idea.problem,
      learningOutcome: idea.lesson.trim().isEmpty && hasContentLibraryContext
          ? 'Not specified in the selected idea.'
          : idea.lesson,
      selectedCharacters: cast,
      visualStyle: BrandDefaults.visualStyle,
      overallTone: 'Warm, relatable, emotionally engaging',
      videoGenerator: 'Runway Gen-3 / Kling / Luma',
      language: 'Hinglish',
      hasReferenceImages: hasReferenceImages,
      storyHook: _buildStoryHookSource(idea),
      additionalInstructions: [
        _buildContentIdeaContext(
          idea,
          ideaId: ideaId,
          category: category,
          characters: cast,
        ),
        additionalInstructions.trim(),
      ].where((block) => block.isNotEmpty).join('\n\n'),
    );

    return renderVideoMasterPrompt(vars);
  }

  String _buildContentIdeaContext(
    HookIdea idea, {
    String? ideaId,
    String? category,
    required List<String> characters,
  }) {
    if (ideaId == null && category == null) return '';

    String sourceValue(String value) =>
        value.trim().isEmpty ? 'Not specified in the selected idea.' : value;
    final storyPromptBlock = buildStorySpecificPromptBlock(idea.readyPrompt);

    return '''
CONTENT LIBRARY SOURCE CONTEXT:
Idea ID: ${ideaId ?? idea.id}
Category: ${category ?? idea.category}
Cover hook: ${sourceValue(idea.cover)}
Opening hook: ${sourceValue(idea.opening)}
Central concept / real-life problem: ${sourceValue(idea.problem)}
Lesson or takeaway: ${sourceValue(idea.lesson)}
Characters involved: ${sourceValue(characters.join(', '))}
Setting: ${sourceValue(idea.setting)}
Production or visual detail: ${sourceValue(idea.sceneDetail)}
Story dialogue: ${sourceValue(idea.dialogue)}
Story conflict / mess: ${sourceValue(idea.mess)}
Parent inner thought: ${sourceValue(idea.innerThought)}
Resolution / ending beat: ${sourceValue(idea.endingBeat)}
Post format: ${sourceValue(idea.postFormat)}
Content strategy: ${sourceValue(idea.strategy)}
Exact quote: ${sourceValue(idea.quote)}
Sensory or visual detail: ${sourceValue(idea.detail)}
Closing beat: ${sourceValue(idea.punchline)}

Use this source context together with the story input and hook source above.
Preserve the selected idea's central concept and story details. Do not treat
missing source fields as permission to change the story or add output sections.
${storyPromptBlock.isEmpty ? '' : '\n$storyPromptBlock'}''';
  }

  /// Builds the authoritative story hook source from a HookIdea.
  StoryHookSource _buildStoryHookSource(HookIdea idea) {
    return StoryHookSource(
      problem: idea.problem,
      twist: _extractTwist(idea),
      resolution: _extractResolution(idea),
      lesson: idea.lesson,
      setting: idea.setting,
      sceneDetail: idea.sceneDetail,
      dialogue: idea.dialogue,
      mess: idea.mess,
      endingBeat: idea.endingBeat,
    );
  }

  String _extractTwist(HookIdea idea) {
    if (idea.storyDetail.isEmpty) return '';
    final lines = idea.storyDetail.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.toLowerCase().startsWith('twist:')) {
        return trimmed.substring(6).trim();
      }
    }
    return '';
  }

  String _extractResolution(HookIdea idea) {
    if (idea.storyDetail.isEmpty) return '';
    final lines = idea.storyDetail.split('\n');
    for (final line in lines) {
      final trimmed = line.trim();
      if (trimmed.toLowerCase().startsWith('resolution:')) {
        return trimmed.substring(11).trim();
      }
    }
    return '';
  }

  /// Parses and validates Gemini's plain-text three-clip response.
  GeminiVideoResult parseResponse(
    String response,
    String fallbackTitle, {
    List<String> requiredCharacters = const [],
  }) {
    return GeminiVideoResult.parseVideoPromptText(
      response,
      fallbackTitle,
      requiredCharacters: requiredCharacters
          .where(kCharacterNames.contains)
          .toSet()
          .toList(),
    );
  }

  /// Validates plain-text output for the current video workflow.
  List<String>? validateResponse(
    String response, {
    List<String> requiredCharacters = const [],
  }) {
    final validation = validateVideoMasterPromptText(
      response,
      requiredCharacters: requiredCharacters
          .where(kCharacterNames.contains)
          .toSet()
          .toList(),
    );
    if (validation.isValid) return null;
    return validation.errors;
  }

  /// Validates historical JSON responses for compatibility tests and tooling.
  @Deprecated('Use validateResponse with plain-text video prompts.')
  List<String>? validateLegacyJsonResponse(Map<String, dynamic> response) {
    final validation = validateVideoMasterPromptJson(response);
    if (validation.isValid) return null;
    return validation.errors;
  }

  /// Generates the master prompt for manual (non-HookIdea) reel generation.
  ///
  /// Uses the same authoritative master template as HookIdea-based generation.
  /// [idea] is the user-provided story idea text.
  /// [selectedCharacters] is the list of selected character names.
  /// [additionalInstructions] are user-provided additions.
  /// [hasReferenceImages] indicates whether Gemini reference images are attached.
  /// [language] is the target language (default: Hinglish).
  String generateMasterPromptFromManual({
    required String idea,
    required List<String> selectedCharacters,
    String additionalInstructions = '',
    bool hasReferenceImages = false,
    String language = 'Hinglish',
  }) {
    final cast = selectedCharacters;

    // Build a StoryHookSource from manual inputs
    final storyHook = StoryHookSource(
      problem: idea,
      twist: '',
      resolution: '',
      lesson: '',
      setting: 'Indian home, warm daylight',
      sceneDetail: '',
      dialogue: '',
      mess: '',
      endingBeat: '',
    );

    final vars = VideoPromptVariables(
      storyTitle: idea.split('\n').first.trim(),
      storyIdea: idea,
      realLifeProblem: idea,
      learningOutcome:
          'A small, believable improvement through caring parenting.',
      selectedCharacters: cast,
      visualStyle: BrandDefaults.visualStyle,
      overallTone: 'Warm, relatable, emotionally engaging',
      videoGenerator: 'Runway Gen-3 / Kling / Luma',
      language: language,
      hasReferenceImages: hasReferenceImages,
      storyHook: storyHook,
      additionalInstructions: additionalInstructions,
    );

    return renderVideoMasterPrompt(vars);
  }
}
