import 'package:flutter_test/flutter_test.dart';

import 'package:reel_audio/brand_system.dart';
import 'package:reel_audio/characters.dart';
import 'package:reel_audio/gemini_video_master_prompt.dart';

void main() {
  group('buildStorySpecificPromptBlock', () {
    test('preserves a supplied prompt and defines precedence clearly', () {
      const storyPrompt = '''
Scene 1: Ria asks to sleep beside Mumma.
Mumma: "Tab tak thodi extra cuddles toh banti hain!"
On-screen text: "Little habits. Big memories."
''';

      final block = buildStorySpecificPromptBlock(storyPrompt);

      expect(block, contains(storyPrompt.trim()));
      expect(block, contains('Preserve the story'));
      expect(block, contains('three connected 10-second clips'));
      expect(block, contains('do not render text in the video'));
      expect(block, contains('video-only output rules'));
    });

    test('returns an empty block when there is no story-specific prompt', () {
      expect(buildStorySpecificPromptBlock('  \n '), isEmpty);
    });
  });

  group('renderVideoMasterPrompt', () {
    test('replaces all placeholders with variable values', () {
      final vars = VideoPromptVariables(
        storyTitle: 'Main Khud Karungi',
        storyIdea: 'Ria wants to put her shoes on herself.',
        realLifeProblem: 'Rushing morning routine.',
        learningOutcome: 'Independence and patience.',
        selectedCharacters: ['Ria', 'Mumma'],
        visualStyle: 'Vibrant 3D animation',
        overallTone: 'Heartwarming and relatable',
        videoGenerator: 'Runway Gen-2',
        language: 'Hinglish',
      );

      final rendered = renderVideoMasterPrompt(vars);

      expect(rendered, contains('Main Khud Karungi'));
      expect(rendered, contains('Ria wants to put her shoes on herself.'));
      expect(rendered, contains('Rushing morning routine.'));
      expect(rendered, contains('Independence and patience.'));
      expect(rendered, contains('Approved characters: Ria, Mumma'));
      expect(rendered, contains('Vibrant 3D animation'));
      expect(rendered, contains('Heartwarming and relatable'));
      expect(rendered, contains('Runway Gen-2'));
      expect(rendered, contains('Hinglish'));
      expect(rendered, isNot(contains('{{')));
    });

    test('includes character descriptions in rendered output', () {
      final vars = VideoPromptVariables(
        storyTitle: 'Test',
        storyIdea: 'Test idea',
        realLifeProblem: 'Test problem',
        learningOutcome: 'Test outcome',
        selectedCharacters: ['Ria', 'Robot'],
        visualStyle: '3D',
        overallTone: 'Playful',
      );

      final rendered = renderVideoMasterPrompt(vars);

      // Should contain descriptions for both characters
      expect(rendered, contains(characterDescription('Ria')));
      expect(rendered, contains(characterDescription('Robot')));
    });

    test('requires video-only prompt output without overlay metadata', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: [],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('CLIP 1 — 0–10 SECONDS'));
      expect(rendered, contains('CLIP 2 — 10–20 SECONDS'));
      expect(rendered, contains('CLIP 3 — 20–30 SECONDS'));
      expect(rendered, contains('Do not return JSON'));
      expect(rendered, isNot(contains('text_overlay')));
    });

    test('does not hardcode "Never add glasses to Ria or Rio"', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Mumma', 'Papa'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, isNot(contains('Never add glasses to Ria or Rio')));
    });

    test('uses generic character consistency rules', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(
        rendered,
        contains('Preserve each character\'s exact face, clothing'),
      );
      expect(rendered, isNot(contains('Ria or Rio')));
      expect(rendered, isNot(contains('Robot, when selected')));
    });

    test(
      'uses reference image instruction when hasReferenceImages is true',
      () {
        final rendered = renderVideoMasterPrompt(
          VideoPromptVariables(
            storyTitle: 'Test',
            storyIdea: 'Test',
            realLifeProblem: 'Test',
            learningOutcome: 'Test',
            selectedCharacters: ['Mumma'],
            visualStyle: '3D',
            overallTone: 'Playful',
            hasReferenceImages: true,
          ),
        );

        expect(
          rendered,
          contains(
            'Use the attached reference images as the definitive references for Mumma',
          ),
        );
        expect(rendered, contains('CHARACTER LOCK'));
        expect(rendered, isNot(contains(characterDescription('Mumma'))));
      },
    );

    test(
      'includes character descriptions when hasReferenceImages is false',
      () {
        final rendered = renderVideoMasterPrompt(
          VideoPromptVariables(
            storyTitle: 'Test',
            storyIdea: 'Test',
            realLifeProblem: 'Test',
            learningOutcome: 'Test',
            selectedCharacters: ['Mumma'],
            visualStyle: '3D',
            overallTone: 'Playful',
            hasReferenceImages: false,
          ),
        );

        expect(rendered, contains('CHARACTER LOCK'));
        expect(
          rendered,
          contains('Use these exact character-library descriptions'),
        );
        expect(rendered, contains(characterDescription('Mumma')));
        expect(
          rendered,
          contains('Preserve each character\'s exact face, clothing'),
        );
      },
    );

    test('prohibits rendered text overlays in video frames', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('Render no visible text in any frame'));
      expect(rendered, contains('Do not add editor metadata'));
      expect(rendered, isNot(contains('on_screen_text')));
      expect(rendered, isNot(contains('caption renderer')));
    });

    test('does not contain Instagram handle', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, isNot(contains('@funlearningwithpalak')));
    });
  });

  group('Regression: Conflicting overlay instructions resolved', () {
    test('video frames must contain no rendered text', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('TEXT-FREE VIDEO'));
      expect(rendered, contains('Render no visible text'));
      expect(rendered, isNot(contains('EDITOR-ONLY OVERLAYS')));
    });

    test('spoken dialogue is separate from overlay text', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('DIALOGUE AND AUDIO'));
      expect(rendered, contains('Spoken dialogue is audio only'));
      expect(rendered, isNot(contains('EDITOR-ONLY OVERLAYS')));
    });

    test('three layers are clearly separated', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('TEXT-FREE VIDEO'));
      expect(rendered, contains('Spoken dialogue is audio only'));
    });
  });

  group('Regression: Dynamic character locks from valid cast', () {
    test('character lock built from validCharacters only', () {
      // Pass an invalid character name along with valid ones
      final vars = VideoPromptVariables(
        storyTitle: 'Test',
        storyIdea: 'Test',
        realLifeProblem: 'Test',
        learningOutcome: 'Test',
        selectedCharacters: ['Ria', 'InvalidCharacter', 'Mumma'],
        visualStyle: '3D',
        overallTone: 'Playful',
      );

      expect(vars.validCharacters, equals(['Ria', 'Mumma']));
      expect(vars.validCharacters, isNot(contains('InvalidCharacter')));
    });

    test('characterDescriptions only includes valid characters', () {
      final vars = VideoPromptVariables(
        storyTitle: 'Test',
        storyIdea: 'Test',
        realLifeProblem: 'Test',
        learningOutcome: 'Test',
        selectedCharacters: ['Ria', 'NotACharacter', 'Robot'],
        visualStyle: '3D',
        overallTone: 'Playful',
      );

      final desc = vars.characterDescriptions;
      expect(desc, contains(characterDescription('Ria')));
      expect(desc, contains(characterDescription('Robot')));
      expect(desc, isNot(contains('standard character appearance')));
    });

    test('rendered output only mentions valid characters', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'FakeCharacter', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('Ria'));
      expect(rendered, contains('Mumma'));
      expect(
        rendered,
        contains(
          'Unrecognized selections (do not depict or replace): FakeCharacter',
        ),
      );
      // Should contain descriptions for valid chars
      expect(rendered, contains(characterDescription('Ria')));
      expect(rendered, contains(characterDescription('Mumma')));
    });

    test('character lock block is built dynamically from valid cast', () {
      final vars = VideoPromptVariables(
        storyTitle: 'Test',
        storyIdea: 'Test',
        realLifeProblem: 'Test',
        learningOutcome: 'Test',
        selectedCharacters: ['Mumma', 'Papa'],
        visualStyle: '3D',
        overallTone: 'Playful',
      );

      final lock = vars.characterLockBlock;
      expect(lock, contains('Mumma'));
      expect(lock, contains('Papa'));
      expect(lock, isNot(contains('Ria')));
      expect(lock, isNot(contains('Rio')));
      expect(lock, isNot(contains('Cuty')));
    });

    test('deduplicates selections and does not replace invalid names', () {
      final vars = VideoPromptVariables(
        storyTitle: 'Test',
        storyIdea: 'Test',
        realLifeProblem: 'Test',
        learningOutcome: 'Test',
        selectedCharacters: ['Rio', 'Ria', 'Rio', 'InvalidCharacter'],
        visualStyle: '3D',
        overallTone: 'Playful',
      );

      expect(vars.validCharacters, ['Rio', 'Ria']);
      expect(
        vars.characterLockBlock,
        contains('Approved characters: Rio, Ria'),
      );
      expect(vars.characterLockBlock, contains('InvalidCharacter'));
      expect(
        vars.characterLockBlock,
        isNot(contains('Approved characters: Ria')),
      );
    });

    test('empty or invalid cast never silently defaults to Ria', () {
      for (final cast in [
        const <String>[],
        const ['InvalidCharacter'],
      ]) {
        final vars = VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: cast,
          visualStyle: '3D',
          overallTone: 'Playful',
        );

        expect(vars.characterLockBlock, contains('Selected brand cast: none'));
        expect(
          vars.characterLockBlock,
          isNot(contains('Approved characters: Ria')),
        );
      }
    });

    test(
      'character lock integration works with references enabled and disabled',
      () {
        for (final withReferences in [false, true]) {
          final vars = VideoPromptVariables(
            storyTitle: 'Test',
            storyIdea: 'Test',
            realLifeProblem: 'Test',
            learningOutcome: 'Test',
            selectedCharacters: ['Ria', 'Rio', 'Cuty'],
            visualStyle: '3D',
            overallTone: 'Playful',
            hasReferenceImages: withReferences,
          );
          final rendered = renderVideoMasterPrompt(vars);

          expect(rendered, isNot(contains('{{CHARACTER_LOCK_BLOCK}}')));
          expect(rendered, contains('Approved characters: Ria, Rio, Cuty'));
          if (withReferences) {
            expect(
              rendered,
              contains(
                'attached reference images as the definitive references',
              ),
            );
            expect(rendered, isNot(contains(characterDescription('Ria'))));
          } else {
            expect(rendered, contains(characterDescription('Ria')));
            expect(rendered, contains(characterDescription('Rio')));
            expect(rendered, contains(characterDescription('Cuty')));
          }
        }
      },
    );
  });

  group('Clip character uniqueness and scene composition', () {
    test(
      'each clip repeats exact cast counts, presence, and position rules',
      () {
        final castCases = [
          const ['Ria'],
          const ['Ria', 'Rio'],
          const ['Ria', 'Rio', 'Cuty'],
          kCharacterNames,
        ];

        for (final cast in castCases) {
          final rendered = renderVideoMasterPrompt(
            VideoPromptVariables(
              storyTitle: 'Character continuity',
              storyIdea: 'Selected characters solve a small everyday problem.',
              realLifeProblem: 'A toy is out of reach.',
              learningOutcome: 'Ask for help safely.',
              selectedCharacters: cast,
              visualStyle: '3D',
              overallTone: 'Warm',
            ),
          );
          final headers = kVideoClipHeaderPattern.allMatches(rendered).toList();

          expect(headers.length, 3);
          expect(
            rendered,
            contains('Character descriptions are identity references'),
          );

          for (var index = 0; index < headers.length; index++) {
            final end = index + 1 < headers.length
                ? headers[index + 1].start
                : rendered.length;
            final clipInstructions = rendered.substring(
              headers[index].end,
              end,
            );
            final normalizedInstructions = clipInstructions.replaceAll(
              RegExp(r'\s+'),
              ' ',
            );

            expect(
              normalizedInstructions,
              contains('SELECTED BRAND CHARACTERS AND COUNTS'),
            );
            expect(
              normalizedInstructions,
              contains('ADDITIONAL STORY CHARACTERS AND COUNTS'),
            );
            expect(
              normalizedInstructions,
              contains('CHARACTERS PHYSICALLY PRESENT OR ABSENT'),
            );
            expect(
              normalizedInstructions,
              contains('ONE POSITION AND MOVEMENT PER INDIVIDUAL'),
            );
            expect(
              normalizedInstructions,
              contains(kAbsoluteCharacterUniqueness),
            );
            for (final character in cast) {
              expect(
                normalizedInstructions,
                contains(
                  '$character: exactly 1 unique individual across the entire '
                  'video; in each scene: exactly 1 if present, otherwise 0; '
                  'this clip: 1 if present, otherwise 0 (absent).',
                ),
              );
            }
          }
        }
      },
    );

    test('empty cast is explicitly absent in every clip', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'No cast',
          storyIdea: 'Show the setting and props.',
          realLifeProblem: 'Not specified.',
          learningOutcome: 'Not specified.',
          selectedCharacters: const [],
          visualStyle: '3D',
          overallTone: 'Warm',
        ),
      );
      final headers = kVideoClipHeaderPattern.allMatches(rendered).toList();

      expect(headers.length, 3);
      for (var index = 0; index < headers.length; index++) {
        final end = index + 1 < headers.length
            ? headers[index + 1].start
            : rendered.length;
        final clipInstructions = rendered.substring(headers[index].end, end);
        expect(
          clipInstructions,
          contains(
            'Selected brand cast: none; zero selected brand individuals',
          ),
        );
        expect(
          clipInstructions,
          contains(
            'Additional story characters may be physically present only when '
            'genuinely required by the supplied story.',
          ),
        );
      }
    });

    test(
      'allows a story-required shopkeeper without changing brand identity',
      () {
        final rendered = renderVideoMasterPrompt(
          VideoPromptVariables(
            storyTitle: 'A helpful shopkeeper',
            storyIdea: 'Ria visits a neighbourhood shop and asks the shopkeeper for help.',
            realLifeProblem: 'Ria cannot reach the counter.',
            learningOutcome: 'Ask a trusted adult for help.',
            selectedCharacters: const ['Ria'],
            overallTone: 'Warm',
          ),
        );

        expect(rendered, contains('Ria visits a neighbourhood shop'));
        expect(
          rendered,
          contains(
            'Additional story characters are allowed when genuinely required',
          ),
        );
        expect(
          rendered,
          contains('Never substitute an additional story character'),
        );
        expect(rendered, contains('Give the exact count for each individual'));
        expect(
          rendered,
          contains('maintain that appearance and identity across all clips'),
        );
      },
    );

    test(
      'allows multiple distinct supporting characters when story requires',
      () {
        final rendered = renderVideoMasterPrompt(
          VideoPromptVariables(
            storyTitle: 'A trip to the market',
            storyIdea:
                'Ria visits a market with Mumma, meets a shopkeeper and a neighbour, '
                'and asks them for help finding a lost bag.',
            realLifeProblem: 'The family cannot find their bag.',
            learningOutcome: 'Stay calm and ask trusted people for help.',
            selectedCharacters: const ['Ria', 'Mumma'],
            overallTone: 'Warm',
          ),
        );

        expect(rendered, contains('meets a shopkeeper and a neighbour'));
        for (final section in [
          'SELECTED BRAND CHARACTERS AND COUNTS',
          'ADDITIONAL STORY CHARACTERS AND COUNTS',
          'ONE POSITION AND MOVEMENT PER INDIVIDUAL',
          'Additional story character inventory',
        ]) {
          expect(rendered, contains(section));
        }
        expect(
          rendered,
          contains('Do not add unnecessary background characters'),
        );
      },
    );

    test('uses the 3D Pixar-inspired default consistently in every clip', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Default style',
          storyIdea: 'Ria shares a toy.',
          realLifeProblem: 'Two children want the same toy.',
          learningOutcome: 'Practice taking turns.',
          selectedCharacters: const ['Ria'],
          visualStyle: BrandDefaults.visualStyle,
          overallTone: 'Warm',
        ),
      );
      final headers = kVideoClipHeaderPattern.allMatches(rendered).toList();

      expect(headers, hasLength(3));
      for (var index = 0; index < headers.length; index++) {
        final end = index + 1 < headers.length
            ? headers[index + 1].start
            : rendered.length;
        final clip = rendered.substring(headers[index].start, end);

        expect(clip, contains(kDefaultVideoVisualStyle));
        expect(clip, contains('VISUAL STYLE'));
        expect(
          clip.replaceAll(RegExp(r'\s+'), ' '),
          contains('apply every visual trait in the VISUAL IDENTITY'),
        );
      }
      expect(rendered, contains('beautiful polished 3D character modelling'));
      expect(rendered, contains('soft cinematic lighting'));
      expect(
        rendered.replaceAll(RegExp(r'\s+'), ' '),
        contains('large, natural and emotionally expressive eyes'),
      );
    });

    test('preserves an explicitly selected alternate style in every clip', () {
      const alternateStyle = 'Hand-painted stop-motion clay animation';
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Alternate style',
          storyIdea: 'Ria plants a seed.',
          realLifeProblem: 'A plant needs care.',
          learningOutcome: 'Be patient and nurture living things.',
          selectedCharacters: const ['Ria'],
          visualStyle: alternateStyle,
          overallTone: 'Gentle',
        ),
      );
      final headers = kVideoClipHeaderPattern.allMatches(rendered).toList();

      expect(headers, hasLength(3));
      for (var index = 0; index < headers.length; index++) {
        final end = index + 1 < headers.length
            ? headers[index + 1].start
            : rendered.length;
        final clip = rendered.substring(headers[index].start, end);

        expect(clip, contains(alternateStyle));
      }
      expect(
        rendered.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'Use the high-quality 3D Pixar-inspired animated family-film '
          'aesthetic unless the user explicitly selects another style.',
        ),
      );
    });
  });

  group('Regression: Story-specific dialogue and actions', () {
    test('prompt demands idea-specific dialogue, not generic placeholders', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Shoe Independence',
          storyIdea: 'Ria wants to put her shoes on herself.',
          realLifeProblem: 'Rushing morning routine.',
          learningOutcome: 'Independence and patience.',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      // Should contain DIALOGUE AND ACTIONS section with specificity requirement
      expect(rendered, contains('DIALOGUE AND ACTIONS'));
      expect(rendered, contains('idea-specific'));
      expect(rendered, contains('concrete'));
      expect(rendered, contains('Replace generic placeholders'));
    });

    test('not every character forced to speak', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma', 'Papa'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('Not every character needs to speak'));
      expect(rendered, contains('silent character who acts is fine'));
    });

    test('Hinglish dialogue required for adults and children', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('Hinglish'));
      expect(rendered, contains('Adults speak natural Hindi or Hinglish'));
      expect(
        rendered,
        contains('children speak short, age-appropriate Hinglish'),
      );
    });
  });

  group('Regression: Clip continuity with exact start/end states', () {
    test('CONTINUITY rules demand exact start/end states', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('CONTINUITY'));
      expect(rendered, contains('exact starting state'));
      expect(rendered, contains('exact ending state'));
      expect(
        rendered,
        contains('character positions, expressions, props, and background'),
      );
      expect(rendered, contains('no teleporting'));
      expect(rendered, contains('unexplained outfit or prop changes'));
    });

    test('Part 2 and Part 3 continuation phrases enforced', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(
        rendered,
        contains('Continuing exactly from Clip 1\'s ending state'),
      );
      expect(
        rendered,
        contains('Continuing exactly from Clip 2\'s ending state'),
      );
      expect(rendered, contains('Do not restart the story'));
    });

    test('continuity rules name every visual element for each clip', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('character positions and expressions'));
      expect(rendered, contains('emotional state'));
      expect(rendered, contains('appearance'));
      expect(rendered, contains('setting and props'));
      expect(rendered, contains('camera framing and movement'));
      expect(rendered, contains('lighting'));
      expect(rendered, contains('starting state'));
      expect(rendered, contains('ending state'));
    });
  });

  group('Regression: Realistic preschool outcomes', () {
    test(
      'prompt forbids implausible claims like cleaning whole house in minutes',
      () {
        final rendered = renderVideoMasterPrompt(
          VideoPromptVariables(
            storyTitle: 'Test',
            storyIdea: 'Test',
            realLifeProblem: 'Test',
            learningOutcome: 'Test',
            selectedCharacters: ['Ria'],
            visualStyle: '3D',
            overallTone: 'Playful',
          ),
        );

        expect(rendered, contains('REALISTIC PRESCHOOL OUTCOMES'));
        expect(rendered, contains('entire house is cleaned in minutes'));
        expect(rendered, contains('tantrum is cured instantly'));
        expect(rendered, contains('child masters an adult skill in one take'));
        expect(rendered, contains('imperfect but caring parenting'));
        expect(rendered, contains('not magic'));
      },
    );

    test('small believable improvement emphasized', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('small, believable improvement'));
      expect(rendered, contains('one manageable step better'));
    });

    test('STORY ACCURACY preserves hook problem/twist/resolution/lesson', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains('STORY ACCURACY'));
      expect(rendered, contains('source of truth'));
      expect(rendered, contains('Preserve the idea'));
      expect(
        rendered,
        contains('central problem, twist, resolution, and lesson'),
      );
      expect(rendered, contains('Do not introduce contradictory events'));
      expect(rendered, contains('unrelated characters'));
      expect(rendered, contains('different moral'));
    });

    test('HOOK SOURCE block injected when storyHook provided', () {
      final hook = StoryHookSource(
        problem: 'Ria refuses shoes',
        twist: 'Mumma offers choice',
        resolution: 'Ria picks red shoes',
        lesson: 'Choice builds cooperation',
        setting: 'Entryway',
        sceneDetail: 'Shoes by door',
        dialogue: 'Mumma: "Red or blue?"',
        mess: 'Ria throws tantrum',
        endingBeat: 'Ria puts on red shoes proudly',
      );

      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
          storyHook: hook,
        ),
      );

      expect(rendered, contains('HOOK SOURCE (authoritative'));
      expect(rendered, contains('Ria refuses shoes'));
      expect(rendered, contains('Mumma offers choice'));
      expect(rendered, contains('Ria picks red shoes'));
      expect(rendered, contains('Choice builds cooperation'));
    });
  });

  group('Legacy JSON validation compatibility', () {
    test('validateVideoMasterPromptJson validates exactly 3 parts', () {
      const validJson = {
        'story_title': 'Test Story',
        'story_foundation':
            'Ria learns to put on her shoes with Mumma\'s help.',
        'parts': [
          {
            'part_number': 1,
            'purpose': 'Hook',
            'setting': 'Entryway',
            'starting_state': 'Ria standing by shoes',
            'action_0_4s': 'Ria picks up red shoe',
            'action_4_8s': 'Ria tries to put it on',
            'action_8_10s': 'Ria struggles, Mumma enters',
            'dialogue': 'Mumma: "Need help, beta?"',
            'text_overlay': 'Morning shoe struggle',
            'ending_state': 'Ria holding shoe, Mumma nearby',
            'continuity_from': 'Opening scene',
            'continuity_into': 'Mumma helps Ria',
            'negative_instructions': 'No extra characters',
            'full_prompt': 'Complete copy-paste-ready video generation prompt for Clip 1 with Ria and Mumma in entryway',
          },
          {
            'part_number': 2,
            'purpose': 'Twist',
            'setting': 'Entryway',
            'starting_state': 'Ria holding shoe, Mumma nearby',
            'action_0_4s': 'Mumma offers choice',
            'action_4_8s': 'Ria picks red shoe',
            'action_8_10s': 'Ria puts it on',
            'dialogue': 'Mumma: "Red or blue?"',
            'text_overlay': 'Choice builds cooperation',
            'ending_state': 'Ria wearing one shoe',
            'continuity_from': 'Clip 1 end',
            'continuity_into': 'Resolution',
            'negative_instructions': 'No extra characters',
            'full_prompt': 'Complete copy-paste-ready video generation prompt for Clip 2 with Ria and Mumma',
          },
          {
            'part_number': 3,
            'purpose': 'Resolution',
            'setting': 'Entryway',
            'starting_state': 'Ria wearing one shoe',
            'action_0_4s': 'Ria puts on second shoe',
            'action_4_8s': 'Ria stands up proudly',
            'action_8_10s': 'Mumma high-fives Ria',
            'dialogue': 'Ria: "Main khud karungi!"',
            'text_overlay': 'Independence! Save this tip.',
            'ending_state': 'Ria ready, Mumma smiling',
            'continuity_from': 'Clip 2 end',
            'continuity_into': 'Loop to start',
            'negative_instructions': 'No extra characters',
            'full_prompt': 'Complete copy-paste-ready video generation prompt for Clip 3 with Ria and Mumma',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(validJson);
      expect(result.isValid, isTrue);
    });

    test('validateVideoMasterPromptJson rejects wrong part count', () {
      const invalidJson = {
        'story_title': 'Test',
        'story_foundation': 'Test',
        'parts': [
          {
            'part_number': 1,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here',
          },
          {
            'part_number': 2,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(invalidJson);
      expect(result.isValid, isFalse);
      expect(result.errors, anyElement(contains('Expected exactly 3 parts')));
    });

    test('validateVideoMasterPromptJson rejects missing required fields', () {
      const invalidJson = {
        'story_title': 'Test',
        'story_foundation': 'Test',
        'parts': [
          {
            'part_number': 1,
            'purpose': 'a',
            'setting': 'b',
            // missing starting_state, action_0_4s, etc.
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(invalidJson);
      expect(result.isValid, isFalse);
      expect(result.errors, anyElement(contains('missing or empty')));
    });

    test('validateVideoMasterPromptJson validates 5 hashtags', () {
      const jsonWithHashtags = {
        'story_title': 'Test',
        'story_foundation': 'Test',
        'hashtags': ['#fun', '#learning', '#kids', '#parenting', '#tips'],
        'parts': [
          {
            'part_number': 1,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 2,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 3,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(jsonWithHashtags);
      expect(result.isValid, isTrue);
    });

    test('validateVideoMasterPromptJson rejects invalid hashtag count', () {
      const jsonWithHashtags = {
        'story_title': 'Test',
        'story_foundation': 'Test',
        'hashtags': ['#one', '#two'],
        'parts': [
          {
            'part_number': 1,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 2,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 3,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(jsonWithHashtags);
      expect(result.isValid, isFalse);
      expect(
        result.errors,
        anyElement(contains('Expected exactly 5 hashtags')),
      );
    });

    test(
      'validateVideoMasterPromptJson validates story-specific visual prompts',
      () {
        const invalidJson = {
          'story_title': 'Test',
          'story_foundation': 'Test',
          'parts': [
            {
              'part_number': 1,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'short',
            },
            {
              'part_number': 2,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'short',
            },
            {
              'part_number': 3,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'short',
            },
          ],
        };

        final result = validateVideoMasterPromptJson(invalidJson);
        expect(result.isValid, isFalse);
        expect(result.errors, anyElement(contains('full_prompt too short')));
      },
    );

    test(
      'validateVideoMasterPromptJson validates character names in full_prompt',
      () {
        const invalidJson = {
          'story_title': 'Test',
          'story_foundation': 'Test',
          'parts': [
            {
              'part_number': 1,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'A random prompt with no character names at all',
            },
            {
              'part_number': 2,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'A random prompt with no character names at all',
            },
            {
              'part_number': 3,
              'purpose': 'a',
              'setting': 'b',
              'starting_state': 'c',
              'action_0_4s': 'd',
              'action_4_8s': 'e',
              'action_8_10s': 'f',
              'dialogue': '',
              'text_overlay': 'g',
              'ending_state': 'h',
              'continuity_from': 'i',
              'continuity_into': 'j',
              'negative_instructions': 'k',
              'full_prompt': 'A random prompt with no character names at all',
            },
          ],
        };

        final result = validateVideoMasterPromptJson(
          invalidJson,
          validCharacterNames: [
            'Ria',
            'Rio',
            'Cuty',
            'Robot',
            'Mumma',
            'Papa',
            'Daadi',
            'Teacher',
          ],
        );
        expect(result.isValid, isFalse);
        expect(
          result.errors,
          anyElement(contains('does not mention any valid character')),
        );
      },
    );

    test('validateVideoMasterPromptJson requires non-empty story-specific text_overlay', () {
      const invalidJson = {
        'story_title': 'Test',
        'story_foundation': 'Test',
        'parts': [
          {
            'part_number': 1,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': '',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 2,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
          {
            'part_number': 3,
            'purpose': 'a',
            'setting': 'b',
            'starting_state': 'c',
            'action_0_4s': 'd',
            'action_4_8s': 'e',
            'action_8_10s': 'f',
            'dialogue': '',
            'text_overlay': 'g',
            'ending_state': 'h',
            'continuity_from': 'i',
            'continuity_into': 'j',
            'negative_instructions': 'k',
            'full_prompt': 'long enough prompt text here with Ria',
          },
        ],
      };

      final result = validateVideoMasterPromptJson(invalidJson);
      expect(result.isValid, isFalse);
      expect(
        result.errors,
        anyElement(contains('text_overlay must be non-empty')),
      );
    });
  });

  group('Plain-text video response validation', () {
    String validResponse() =>
        '''
CLIP 1 — 0–10 SECONDS
STORY CONTEXT: Ria is learning to put on her shoes.
DURATION: exactly 10 seconds.
FORMAT: vertical 9:16.
CHARACTER LOCK: Ria — ${characterDescription('Ria')}
SETTING AND PROPS: A bright entryway, red and blue shoes by the door.
STARTING STATE: Ria sits on the floor, arms crossed, facing the shoes.
CAMERA: Medium shot, gently moving closer to Ria's expression.
ACTION TIMELINE: 0–3s Ria pushes the shoes away; 3–7s she looks at Mumma; 7–10s Mumma kneels beside her.
DIALOGUE AND AUDIO: Mumma speaks naturally in Hinglish.
LIGHTING AND VISUAL STYLE: Soft warm daylight and consistent 3D animation.
ENDING STATE: Ria looks at both shoes while Mumma kneels on her left.
CONTINUITY INTO CLIP 2: Preserve these exact positions, shoes, clothes, and lighting.
NEGATIVE INSTRUCTIONS: No text, no extra characters, no changed clothing.

CLIP 2 — 10–20 SECONDS
STORY CONTEXT: Continue the shoe-choice story without changing its lesson.
DURATION: exactly 10 seconds.
FORMAT: vertical 9:16.
CHARACTER LOCK: Ria — ${characterDescription('Ria')}
SETTING AND PROPS: Same entryway, same shoes, same daylight.
STARTING STATE: Ria looks at both shoes; Mumma kneels on her left.
CAMERA: Match Clip 1 framing and move gently toward the shoes.
ACTION TIMELINE: Continuing exactly from Clip 1's ending state, Mumma offers a choice and Ria points to the red shoe.
DIALOGUE AND AUDIO: Mumma asks in natural Hinglish; Ria answers with a short phrase.
LIGHTING AND VISUAL STYLE: Match Clip 1 exactly.
ENDING STATE: Ria holds the red shoe while Mumma remains on her left.
CONTINUITY INTO CLIP 3: Keep the same people, positions, shoes, background, and light.
NEGATIVE INSTRUCTIONS: No text, no extra characters, no scene reset.

CLIP 3 — 20–30 SECONDS
STORY CONTEXT: Finish the same story with a small, realistic improvement.
DURATION: exactly 10 seconds.
FORMAT: vertical 9:16.
CHARACTER LOCK: Ria — ${characterDescription('Ria')}
SETTING AND PROPS: Same entryway and shoes, unchanged from Clip 2.
STARTING STATE: Ria holds the red shoe; Mumma remains kneeling on her left.
CAMERA: Match Clip 2, then gently widen to reveal the doorway.
ACTION TIMELINE: Continuing exactly from Clip 2's ending state, Ria tries the shoe and Mumma encourages her.
DIALOGUE AND AUDIO: Use only a brief, natural Hinglish line if useful.
LIGHTING AND VISUAL STYLE: Keep the established warm light and visual style.
ENDING STATE: Ria stands wearing her red shoes beside Mumma, ready to go.
CONTINUITY INTO NEXT CLIP: End on a visually satisfying still frame.
NEGATIVE INSTRUCTIONS: No text, no extra characters, no magical resolution.
''';

    test('validates exactly three detailed, connected clip prompts', () {
      final result = validateVideoMasterPromptText(
        validResponse(),
        requiredCharacters: const ['Ria'],
      );

      expect(result.isValid, isTrue, reason: result.errors.join('; '));
    });

    test('rejects JSON output', () {
      final result = validateVideoMasterPromptText('{"parts": []}');

      expect(result.isValid, isFalse);
      expect(
        result.errors,
        contains('Expected plain-text video prompts, not JSON.'),
      );
    });

    test('rejects a non-vertical 9:16 format', () {
      final result = validateVideoMasterPromptText(
        validResponse().replaceAll(
          'FORMAT: vertical 9:16.',
          'FORMAT: horizontal 9:16.',
        ),
      );

      expect(result.isValid, isFalse);
      expect(result.errors, anyElement(contains('vertical 9:16 format')));
    });

    test(
      'rejects missing clips, duration, format, continuity, or character lock',
      () {
        final response = validResponse()
            .replaceFirst('CLIP 3 — 20–30 SECONDS\n', '')
            .replaceFirst(
              'DURATION: exactly 10 seconds.',
              'DURATION: 8 seconds.',
            )
            .replaceFirst('FORMAT: vertical 9:16.', 'FORMAT: square.')
            .replaceFirst(
              'Continuing exactly from Clip 1\'s ending state',
              'Starting a new story',
            )
            .replaceFirst(
              'CHARACTER LOCK: Ria — ${characterDescription('Ria')}',
              'CHARACTER NOTES: none',
            );
        final result = validateVideoMasterPromptText(
          response,
          requiredCharacters: const ['Ria'],
        );

        expect(result.isValid, isFalse);
        expect(result.errors, anyElement(contains('exactly 3 clip sections')));
        expect(result.errors, anyElement(contains('10-second duration')));
        expect(result.errors, anyElement(contains('vertical 9:16')));
        expect(result.errors, anyElement(contains('character lock')));
        expect(result.errors, anyElement(contains('continue from Clip 1')));
      },
    );
  });

  group('Regression: Preservation of existing idea content', () {
    test('all story input fields preserved in rendered prompt', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Main Khud Karungi',
          storyIdea: 'Ria wants to put her shoes on herself.',
          realLifeProblem: 'Rushing morning routine.',
          learningOutcome: 'Independence and patience.',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: 'Vibrant 3D animation',
          overallTone: 'Heartwarming and relatable',
          videoGenerator: 'Runway Gen-2',
          language: 'Hinglish',
        ),
      );

      expect(rendered, contains('Main Khud Karungi'));
      expect(rendered, contains('Ria wants to put her shoes on herself.'));
      expect(rendered, contains('Rushing morning routine.'));
      expect(rendered, contains('Independence and patience.'));
      expect(rendered, contains('Ria, Mumma'));
      expect(rendered, contains('Vibrant 3D animation'));
      expect(rendered, contains('Heartwarming and relatable'));
      expect(rendered, contains('Runway Gen-2'));
      expect(rendered, contains('Hinglish'));
    });

    test('character descriptions match library exactly', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma', 'Daadi'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, contains(characterDescription('Ria')));
      expect(rendered, contains(characterDescription('Mumma')));
      expect(rendered, contains(characterDescription('Daadi')));
    });

    test('STORY HOOK block preserves all hook fields when provided', () {
      final hook = StoryHookSource(
        problem: 'Shoe refusal',
        twist: 'Choice offered',
        resolution: 'Shoe chosen',
        lesson: 'Choice empowers',
        setting: 'Entryway',
        sceneDetail: 'Shoes by door',
        dialogue: 'Mumma: "Pick one"',
        mess: 'Tantrum',
        endingBeat: 'Happy feet',
      );

      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria', 'Mumma'],
          visualStyle: '3D',
          overallTone: 'Playful',
          storyHook: hook,
        ),
      );

      // All hook fields preserved
      expect(rendered, contains('Shoe refusal'));
      expect(rendered, contains('Choice offered'));
      expect(rendered, contains('Shoe chosen'));
      expect(rendered, contains('Choice empowers'));
      expect(rendered, contains('Entryway'));
      expect(rendered, contains('Shoes by door'));
      expect(rendered, contains('Mumma: "Pick one"'));
      expect(rendered, contains('Tantrum'));
      expect(rendered, contains('Happy feet'));
    });

    test('no placeholders remain after rendering', () {
      final rendered = renderVideoMasterPrompt(
        VideoPromptVariables(
          storyTitle: 'Test',
          storyIdea: 'Test',
          realLifeProblem: 'Test',
          learningOutcome: 'Test',
          selectedCharacters: ['Ria'],
          visualStyle: '3D',
          overallTone: 'Playful',
        ),
      );

      expect(rendered, isNot(contains('{{')));
    });
  });
}
