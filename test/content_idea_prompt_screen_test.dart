import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reel_audio/content_axes.dart';
import 'package:reel_audio/content_idea_prompt_screen.dart';
import 'package:reel_audio/content_library_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'automatically shows and copies the full prompt for the selected idea',
    (tester) async {
      const endingMarker = 'FULL_PROMPT_END_MARKER';
      final idea = ContentIdea(
        id: 'quick-idea-42',
        title: 'The Tall Block Tower',
        category: 'Learning Lesson',
        collectionId: 'learning',
        format: 'Reel',
        problem: 'A toddler becomes frustrated when a block tower falls.',
        lesson: 'Trying again can be a small win.',
        opening: 'The tower wobbles, then tips over.',
        storyDetail:
            '${'The child carefully stacks another block. ' * 500}$endingMarker',
        characterIds: const ['ria'],
        caption: 'Small tries count.',
        isCustom: false,
        status: IdeaStatus.idea,
        notes: '',
        sourceType: 'QuickIdea',
      );
      String? copiedText;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copiedText = (call.arguments as Map)['text'] as String;
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await tester.pumpWidget(
        MaterialApp(home: ContentIdeaPromptScreen(idea: idea)),
      );
      await tester.pumpAndSettle();

      expect(find.text('The Tall Block Tower'), findsOneWidget);
      expect(find.text('ID: quick-idea-42'), findsOneWidget);
      expect(find.text('Copy Prompt'), findsOneWidget);
      final prompt = tester
          .widget<TextField>(find.byType(TextField))
          .controller!
          .text;
      expect(prompt, contains('Idea ID: quick-idea-42'));
      expect(prompt, contains('Category: Learning Lesson'));
      expect(prompt, contains('CLIP 1 — 0–10 SECONDS'));
      expect(prompt, contains('CLIP 2 — 10–20 SECONDS'));
      expect(prompt, contains('CLIP 3 — 20–30 SECONDS'));
      expect(prompt, contains('Return exactly three clip sections'));
      expect(prompt, contains(endingMarker));

      await tester.tap(find.text('Copy Prompt'));
      await tester.pumpAndSettle();

      expect(copiedText, prompt);
      expect(find.text('Prompt copied successfully'), findsOneWidget);
    },
  );
}
