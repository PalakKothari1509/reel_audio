import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_key_store.dart';
import 'content_ideas.dart';
import 'content_studio_service.dart';
import 'idea_input_screen.dart';
import 'prompt_preview.dart';
import 'projects.dart';
import 'reel_prompt_generator.dart';

class ImagePromptScreen extends StatelessWidget {
  final ApiKeyStore keyStore;

  const ImagePromptScreen({super.key, required this.keyStore});

  @override
  Widget build(BuildContext context) {
    return IdeaInputScreen(
      feature: ContentFeature.imagePrompt,
      onGenerate:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            caption,
            pinnedComment,
            hook,
          }) async {
            try {
              final result = await generateImagePrompt(
                idea: idea,
                characters: characters,
                additionalInstructions: additionalInstructions,
                apiKey: keyStore.getGeminiApiKey(),
              );
              if (context.mounted) {
                await _showPromptResults(context, 'Image Prompt', [
                  result.prompt,
                ]);
              }
            } catch (error) {
              if (context.mounted) _showError(context, error);
            }
          },
      onGeneratePromptOnly:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            hook,
          }) {
            final prompt = buildImageGenerationPrompt(
              idea: idea,
              characters: characters,
              additionalInstructions: additionalInstructions,
            );
            prompt.showPromptOnly(
              context: context,
              title: 'Image Prompt',
              modelName: 'gemini-3.8-flash',
              generationConfig: const {
                'temperature': 0.7,
                'maxOutputTokens': 4096,
              },
            );
          },
    );
  }
}

class CarouselPromptsScreen extends StatelessWidget {
  final ApiKeyStore keyStore;

  const CarouselPromptsScreen({super.key, required this.keyStore});

  @override
  Widget build(BuildContext context) {
    const slideCount = 5;
    return IdeaInputScreen(
      feature: ContentFeature.carouselPrompts,
      onGenerate:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            caption,
            pinnedComment,
            hook,
          }) async {
            try {
              final result = await generateCarouselPromptsWithPreview(
                context: context,
                idea: idea,
                slideCount: slideCount,
                characters: characters,
                additionalInstructions: additionalInstructions,
                apiKey: keyStore.getGeminiApiKey(),
                useSheet: true,
              );
              if (context.mounted) {
                await _showPromptResults(
                  context,
                  result.title,
                  result.slides.map((slide) => slide.prompt).toList(),
                );
              }
            } catch (error) {
              if (context.mounted) _showError(context, error);
            }
          },
      onGeneratePromptOnly:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            hook,
          }) {
            final prompt = buildCarouselPromptsPrompt(
              idea: idea,
              slideCount: slideCount,
              characters: characters,
              additionalInstructions: additionalInstructions,
            );
            prompt.showPromptOnly(
              context: context,
              title: 'Carousel Prompts',
              modelName: 'gemini-3.8-flash',
              generationConfig: kCarouselGenConfig,
            );
          },
    );
  }
}

class GeminiVideoScreen extends StatelessWidget {
  final ApiKeyStore keyStore;
  final HookIdea? preSelectedHook;
  final String? initialStoryText;
  final String? projectId;

  const GeminiVideoScreen({
    super.key,
    required this.keyStore,
    this.preSelectedHook,
    this.initialStoryText,
    this.projectId,
  });

  @override
  Widget build(BuildContext context) {
    return IdeaInputScreen(
      feature: ContentFeature.geminiVideo,
      initialHook: preSelectedHook,
      onGenerate:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            caption,
            pinnedComment,
            hook,
          }) async {
            try {
              final generator = ReelPromptGenerator();
              String prompt;

              // Use the hook from the callback if provided, otherwise use preSelectedHook
              final effectiveHook = hook ?? preSelectedHook;

              if (effectiveHook != null) {
                // Use the new ReelPromptGenerator with the HookIdea
                // Pass initialStoryText as storyOverride if provided
                prompt = generator.generateMasterPrompt(
                  idea: effectiveHook,
                  selectedCharacters: characters,
                  additionalInstructions: additionalInstructions,
                  hasReferenceImages: false,
                  storyOverride: initialStoryText,
                );
              } else {
                // Manual path: use the same authoritative template via ReelPromptGenerator
                prompt = generator.generateMasterPromptFromManual(
                  idea: idea,
                  selectedCharacters: characters,
                  additionalInstructions: additionalInstructions,
                  hasReferenceImages: false,
                );
              }

              final key = keyStore.getGeminiApiKey();

              final text = await prompt.withPromptPreview<String>(
                context: context,
                title: 'Master 30-Second Reel (3 Clips)',
                modelName: 'gemini-3.8-flash',
                generationConfig: kVideoPromptTextGenConfig,
                useSheet: true,
                onSend: () async {
                  return geminiText(
                    prompt,
                    apiKey: key,
                    responseMimeType: null,
                  );
                },
              );

              // Use centralized parser for both HookIdea and manual paths
              final result = generator.parseResponse(
                text,
                idea,
                requiredCharacters: characters,
              );

              if (result.validationErrors.isNotEmpty) {
                throw Exception(
                  'Validation failed: ${result.validationErrors.join('; ')}',
                );
              }

              if (result.parts.isEmpty) {
                throw Exception('Gemini returned no video prompts.');
              }

              if (context.mounted) {
                await _showPromptResults(
                  context,
                  result.storyTitle,
                  result.parts.map((part) => part.promptText).toList(),
                );
              }

              // Persist the raw Gemini response so the project can reopen
              // without calling Gemini again.
              if (projectId != null) {
                await ProjectStore.update(
                  projectId!,
                  (p) => p.copyWith(promptsJson: text),
                );
              }
            } catch (error) {
              if (context.mounted) _showError(context, error);
            }
          },
      onGeneratePromptOnly:
          ({
            required idea,
            required characters,
            required additionalInstructions,
            readyPrompt,
            hook,
          }) {
            String prompt;
            if (hook != null) {
              final generator = ReelPromptGenerator();
              prompt = generator.generateMasterPrompt(
                idea: hook,
                selectedCharacters: characters,
                additionalInstructions: additionalInstructions,
                hasReferenceImages: false,
                storyOverride: initialStoryText,
              );
            } else {
              // Manual path: use the same authoritative template
              final generator = ReelPromptGenerator();
              prompt = generator.generateMasterPromptFromManual(
                idea: idea,
                selectedCharacters: characters,
                additionalInstructions: additionalInstructions,
                hasReferenceImages: false,
              );
            }
            prompt.showPromptOnly(
              context: context,
              title: 'Master 30-Second Reel (3 Clips)',
              modelName: 'gemini-3.8-flash',
              generationConfig: kVideoPromptTextGenConfig,
            );
          },
    );
  }
}

Future<void> _showPromptResults(
  BuildContext context,
  String title,
  List<String> prompts,
) async {
  final text = prompts
      .asMap()
      .entries
      .map((entry) {
        return 'PART ${entry.key + 1}\n${entry.value}';
      })
      .join('\n\n');

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.8,
        child: Column(
          children: [
            ListTile(
              title: Text(title),
              trailing: IconButton(
                tooltip: 'Copy prompts',
                icon: const Icon(Icons.copy),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: text));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Prompts copied')),
                    );
                  }
                },
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: SelectableText(text),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

void _showError(BuildContext context, Object error) {
  if (error.toString().contains('User cancelled')) return;
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('Could not generate content: $error')));
}

String buildImageGenerationPrompt({
  required String idea,
  required List<String> characters,
  String additionalInstructions = '',
}) {
  final characterLock = _buildCharacterLock(characters);
  return '''
Generate an image prompt for the following story idea:

IDEA: $idea

CHARACTERS: ${characters.join(', ')}

CHARACTER LOCK:
$characterLock

ADDITIONAL INSTRUCTIONS: $additionalInstructions

VISUAL STYLE:
Soft 3D Pixar-Disney animation style, vertical 9:16, warm natural lighting, semi-realistic quality, cream background.

NEGATIVE INSTRUCTIONS:
No distorted hands or anatomy, no floating objects, no blurry faces.
NO on-screen text of any kind: no captions, titles, subtitles, speech bubbles, readable signs, logos or watermarks. Text is added later in the editor.
No closing card, moral, quote or summary at the end.

OUTPUT FORMAT:
Return a JSON object with these fields:
{
  "prompt": "The complete image generation prompt text",
  "negativePrompt": "Negative prompt for the image generator"
}
''';
}

String _buildCharacterLock(List<String> characters) {
  final buffer = StringBuffer();
  for (final c in characters) {
    buffer.writeln('- $c');
  }
  return buffer.toString();
}
