// ── WorksheetImageAnalyzer ────────────────────────────────────────────────────
//
// PHASE 1 / PHASE 8 of the Worksheet Prompt Generator.
//
// The existing app only ever sent Gemini text (see `gemini_call.dart` and
// `content_studio_service.dart`'s `_geminiText`). The `google_generative_ai`
// package already in pubspec.yaml (0.4.7) and the Gemini REST API it wraps
// both support multimodal input — an image can be sent as a base64
// `inlineData` part alongside the text prompt. This file adds that one new
// capability, reusing the SAME retry/backoff/daily-limit helpers from
// `gemini_call.dart` (`geminiPost`, `geminiBusyMessage`, `isDailyLimit`) that
// every other Gemini call in this app already relies on, so a vision call
// gets identical "Gemini is busy, try again" handling instead of a second,
// divergent implementation.
//
// This service only ANALYSES an uploaded worksheet image — it never claims to
// generate or edit one.

import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import 'gemini_call.dart';

/// Image formats this app will send to Gemini. Anything else is rejected
/// up front with a clear error instead of being sent and failing remotely.
const Set<String> kSupportedWorksheetImageMimeTypes = {
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/heic',
  'image/heif',
};

/// Gemini's inline-image limit is generous, but a multi-megabyte photo is
/// still slow to upload and base64-encode on a phone. Capped well below the
/// API limit so the error surfaces immediately with a clear message instead
/// of a slow timeout.
const int kMaxWorksheetImageBytes = 8 * 1024 * 1024; // 8 MB

/// Thrown for any problem with the image itself (format, size, missing) —
/// kept distinct from Gemini/network failures so the UI can show the right
/// message and, for format/size, avoid even attempting a network call.
class WorksheetImageError implements Exception {
  final String message;
  const WorksheetImageError(this.message);
  @override
  String toString() => message;
}

/// Thrown when Gemini's analysis could not be used — e.g. it returned no
/// readable text, invalid JSON, or every field empty. Callers must show this
/// to the user and offer retry rather than inventing worksheet content.
class WorksheetAnalysisException implements Exception {
  final String message;
  const WorksheetAnalysisException(this.message);
  @override
  String toString() => message;
}

/// One structured activity section detected on the original worksheet.
class WorksheetActivity {
  final String heading;
  final String description;
  final String type; // e.g. tracing, circling, drawing, writing, matching

  const WorksheetActivity({
    required this.heading,
    required this.description,
    this.type = '',
  });

  factory WorksheetActivity.fromJson(Map<String, dynamic> json) =>
      WorksheetActivity(
        heading: (json['heading'] as String? ?? '').trim(),
        description: (json['description'] as String? ?? '').trim(),
        type: (json['type'] as String? ?? '').trim(),
      );

  Map<String, dynamic> toJson() => {
        'heading': heading,
        'description': description,
        'type': type,
      };
}

/// A single structured improvement suggestion (Workflow 3). Carries its own
/// accept/reject/edit state so the approval screen can show and mutate it
/// without a separate shadow model.
class WorksheetSuggestion {
  final String category; // one of the 7 Phase 7 categories
  final String suggestion;
  bool accepted;
  String editedText;

  WorksheetSuggestion({
    required this.category,
    required this.suggestion,
    this.accepted = true,
    String? editedText,
  }) : editedText = editedText ?? suggestion;

  factory WorksheetSuggestion.fromJson(Map<String, dynamic> json) =>
      WorksheetSuggestion(
        category: (json['category'] as String? ?? '').trim(),
        suggestion: (json['suggestion'] as String? ?? '').trim(),
      );
}

/// The result of analysing one uploaded worksheet image with Gemini.
///
/// Every field is "what Gemini actually read" — nothing here is invented by
/// this app. [unclearNotes] carries anything Gemini flagged as ambiguous or
/// unreadable (Phase 5 / Phase 6: "flag the uncertainty instead of
/// guessing").
class WorksheetImageAnalysis {
  final String topic;
  final String title;
  final String learningObjective;
  final String ageSuitability;
  final List<String> visibleText;
  final List<String> instructions;
  final List<String> questions;
  final List<String> lettersAndNumbers;
  final List<WorksheetActivity> activities;
  final List<String> illustrations;
  final String layoutNotes;
  final List<String> unclearNotes;
  final List<WorksheetSuggestion> improvementSuggestions;

  const WorksheetImageAnalysis({
    required this.topic,
    required this.title,
    required this.learningObjective,
    required this.ageSuitability,
    required this.visibleText,
    required this.instructions,
    required this.questions,
    required this.lettersAndNumbers,
    required this.activities,
    required this.illustrations,
    required this.layoutNotes,
    required this.unclearNotes,
    this.improvementSuggestions = const [],
  });

  List<String> get activityNames =>
      activities.map((a) => a.heading).where((h) => h.isNotEmpty).toList();

  bool get isEffectivelyEmpty =>
      topic.isEmpty &&
      title.isEmpty &&
      visibleText.isEmpty &&
      instructions.isEmpty &&
      questions.isEmpty &&
      lettersAndNumbers.isEmpty &&
      activities.isEmpty &&
      illustrations.isEmpty;

  factory WorksheetImageAnalysis.fromJson(Map<String, dynamic> json) {
    List<String> strList(dynamic v) => (v as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        const [];

    final activities = ((json['activities'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => WorksheetActivity.fromJson(m.cast<String, dynamic>()))
        .toList();

    final suggestions = ((json['improvementSuggestions'] as List?) ?? const [])
        .whereType<Map>()
        .map((m) => WorksheetSuggestion.fromJson(m.cast<String, dynamic>()))
        .toList();

    return WorksheetImageAnalysis(
      topic: (json['topic'] as String? ?? '').trim(),
      title: (json['title'] as String? ?? '').trim(),
      learningObjective: (json['learningObjective'] as String? ?? '').trim(),
      ageSuitability: (json['ageSuitability'] as String? ?? '').trim(),
      visibleText: strList(json['visibleText']),
      instructions: strList(json['instructions']),
      questions: strList(json['questions']),
      lettersAndNumbers: strList(json['lettersAndNumbers']),
      activities: activities,
      illustrations: strList(json['illustrations']),
      layoutNotes: (json['layoutNotes'] as String? ?? '').trim(),
      unclearNotes: strList(json['unclearNotes']),
      improvementSuggestions: suggestions,
    );
  }

  /// Renders this analysis as the "ANALYSED WORKSHEET CONTENT" block that
  /// every prompt builder passes to [WorksheetMasterTheme.assemble].
  String toPromptBlock() {
    final b = StringBuffer();
    if (topic.isNotEmpty) b.writeln('Topic: $topic');
    if (title.isNotEmpty) b.writeln('Title: $title');
    if (learningObjective.isNotEmpty) {
      b.writeln('Learning objective: $learningObjective');
    }
    if (ageSuitability.isNotEmpty) b.writeln('Age suitability: $ageSuitability');
    if (visibleText.isNotEmpty) {
      b.writeln('All visible text (verbatim, do not rewrite):');
      for (final t in visibleText) {
        b.writeln('  - $t');
      }
    }
    if (instructions.isNotEmpty) {
      b.writeln('Instructions (verbatim):');
      for (final t in instructions) {
        b.writeln('  - $t');
      }
    }
    if (questions.isNotEmpty) {
      b.writeln('Questions (verbatim):');
      for (final t in questions) {
        b.writeln('  - $t');
      }
    }
    if (lettersAndNumbers.isNotEmpty) {
      b.writeln('Letters and numbers shown: ${lettersAndNumbers.join(', ')}');
    }
    if (activities.isNotEmpty) {
      b.writeln('Activity sections, in original order (do not reorder, add or remove):');
      for (var i = 0; i < activities.length; i++) {
        final a = activities[i];
        b.writeln(
            '  ${i + 1}. ${a.heading}${a.type.isEmpty ? '' : ' (${a.type})'} — ${a.description}');
      }
    }
    if (illustrations.isNotEmpty) {
      b.writeln('Original illustrations (colour these; do not replace with unrelated objects):');
      for (final t in illustrations) {
        b.writeln('  - $t');
      }
    }
    if (layoutNotes.isNotEmpty) b.writeln('Original layout notes: $layoutNotes');
    if (unclearNotes.isNotEmpty) {
      b.writeln('FLAGGED AS UNCLEAR (do not guess — these are explicitly uncertain):');
      for (final t in unclearNotes) {
        b.writeln('  - $t');
      }
    }
    return b.toString().trim();
  }
}

/// Which workflow is asking for analysis — each needs a slightly different
/// extraction focus from the same uploaded image.
enum WorksheetAnalysisMode { colour, conversion, improvement }

const String _modelName = 'gemini-3.8-flash';
const List<String> _fallbackModels = [
  'gemini-3.7-flash',
  'gemini-3.6-flash',
  'gemini-2.5-flash',
];
const Duration _visionTimeout = Duration(seconds: 180);

String _promptFor(WorksheetAnalysisMode mode) {
  switch (mode) {
    case WorksheetAnalysisMode.colour:
      return '''
Look carefully at the attached black-and-white (or lightly coloured) children's
worksheet image. Extract EXACTLY what is already on the page — do not invent,
correct, add, remove or reorder anything.

Report: all visible text, instructions, questions, letters and numbers, each
activity section (heading, description, type — tracing/circling/drawing/
writing/matching), every illustration present, the original layout/activity
positions, the overall topic, a short title, and the learning objective if it
is inferable. If any part of the image is too unclear to read with
confidence, list it in "unclearNotes" instead of guessing at it.''';
    case WorksheetAnalysisMode.conversion:
      return '''
Look carefully at the attached photograph of a manually prepared (handwritten
or printed) children's worksheet. Extract the title, all readable text,
instructions, questions, activity types, the activity sequence, numbers and
letters, illustrations, and the learning objective and original structure.
Preserve the educational content exactly — do not invent questions or
activities, silently correct or rewrite wording, omit readable content, or
change numbers, letters or the learning objective. If any handwritten or
printed text is unclear, ambiguous, or only partly legible, list the exact
unclear portion in "unclearNotes" so the user can confirm or correct it —
never guess at it.''';
    case WorksheetAnalysisMode.improvement:
      return '''
Look carefully at the attached worksheet inspiration screenshot. Identify the
topic, the learning objective, age suitability if inferable, the activity
ideas present, the layout, and the overall educational value. Then, in
"improvementSuggestions", propose structured suggestions covering exactly
these 7 categories: "Learning objective", "Activity quality", "Child
engagement", "Age appropriateness", "Layout and readability", "Additional or
improved activities", "Overall worksheet composition". Each suggestion is one
clear, actionable sentence. Also extract whatever visible text, instructions,
activities and illustrations are already present, same as for any worksheet
analysis. If anything is unclear, list it in "unclearNotes".''';
  }
}

/// Analyses one worksheet image with Gemini's multimodal input and returns a
/// structured [WorksheetImageAnalysis].
///
/// Throws [WorksheetImageError] for a bad image (format/size) before ever
/// calling the network, and [WorksheetAnalysisException] if Gemini's answer
/// cannot be used (empty, unparsable, or nothing readable was found) — this
/// app never falls back to inventing worksheet content silently.
Future<WorksheetImageAnalysis> analyzeWorksheetImage({
  required Uint8List imageBytes,
  required String mimeType,
  required String apiKey,
  required WorksheetAnalysisMode mode,
  void Function(String message)? onWait,
}) async {
  if (imageBytes.isEmpty) {
    throw const WorksheetImageError('No worksheet image was selected.');
  }
  final normalizedMime = mimeType.toLowerCase().trim();
  if (!kSupportedWorksheetImageMimeTypes.contains(normalizedMime)) {
    throw WorksheetImageError(
      'Unsupported image format ($mimeType). Please use a JPEG, PNG, WEBP or HEIC photo.',
    );
  }
  if (imageBytes.length > kMaxWorksheetImageBytes) {
    final mb = (imageBytes.length / (1024 * 1024)).toStringAsFixed(1);
    throw WorksheetImageError(
      'This image is too large ($mb MB). Please choose a smaller photo (max '
      '${kMaxWorksheetImageBytes ~/ (1024 * 1024)} MB) and try again.',
    );
  }

  final analysisPrompt = '''
You are analysing a children's worksheet image for "Fun Learning With Palak",
a preschool-learning brand. Respond with ONLY valid JSON, no markdown, no
extra commentary, matching exactly this shape:

{
  "topic": "short topic, e.g. Counting 1-5",
  "title": "a short worksheet title",
  "learningObjective": "one sentence, or empty string if not inferable",
  "ageSuitability": "e.g. 3-5 years, or empty string if not inferable",
  "visibleText": ["every piece of visible text, verbatim"],
  "instructions": ["every instruction line, verbatim"],
  "questions": ["every question, verbatim"],
  "lettersAndNumbers": ["every letter or number shown"],
  "activities": [{"heading": "...", "description": "...", "type": "tracing|circling|drawing|writing|matching|other"}],
  "illustrations": ["every illustration present, described"],
  "layoutNotes": "brief note on the original layout and activity positions",
  "unclearNotes": ["anything you could not read with confidence — be specific"],
  "improvementSuggestions": [{"category": "...", "suggestion": "..."}]
}

${_promptFor(mode)}

Do not guess at anything you listed in "unclearNotes". Leave fields empty
(empty string or empty array) rather than inventing content that is not
actually on the page.
''';

  final text = await _visionGeminiText(
    prompt: analysisPrompt,
    imageBytes: imageBytes,
    mimeType: normalizedMime,
    apiKey: apiKey,
    onWait: onWait,
  );

  Map<String, dynamic> json;
  try {
    final decoded = jsonDecode(_stripCodeFence(text));
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('not an object');
    }
    json = decoded;
  } catch (_) {
    throw const WorksheetAnalysisException(
      'Gemini did not return a usable analysis for this image. Please try again.',
    );
  }

  final analysis = WorksheetImageAnalysis.fromJson(json);
  if (analysis.isEffectivelyEmpty) {
    throw const WorksheetAnalysisException(
      'Gemini could not read this worksheet image (it may be too blurry, dark, '
      'or at an angle). Please try a clearer photo.',
    );
  }
  return analysis;
}

String _stripCodeFence(String text) {
  var t = text.trim();
  if (t.startsWith('```')) {
    final firstNewline = t.indexOf('\n');
    if (firstNewline != -1) t = t.substring(firstNewline + 1);
    if (t.endsWith('```')) t = t.substring(0, t.length - 3);
  }
  return t.trim();
}

/// Calls Gemini with one text part and one inline-image part, reusing the
/// same [geminiPost] retry/backoff/daily-limit machinery every other Gemini
/// call in this app uses, and the same model-fallback-chain approach as
/// `content_studio_service.dart`'s `_geminiText`.
Future<String> _visionGeminiText({
  required String prompt,
  required Uint8List imageBytes,
  required String mimeType,
  required String apiKey,
  void Function(String message)? onWait,
}) async {
  final base64Image = base64Encode(imageBytes);
  final body = jsonEncode({
    'contents': [
      {
        'parts': [
          {'text': prompt},
          {
            'inlineData': {'mimeType': mimeType, 'data': base64Image},
          },
        ],
      },
    ],
    'generationConfig': {
      'temperature': 0.4,
      'maxOutputTokens': 4096,
      'responseMimeType': 'application/json',
    },
  });

  final models = [_modelName, ..._fallbackModels];
  Exception? lastError;

  for (final model in models) {
    final http.Response response;
    try {
      response = await geminiPost(
        model: model,
        apiKey: apiKey,
        body: body,
        timeout: _visionTimeout,
        onWait: onWait,
      );
    } on Exception catch (e) {
      // Network/connection failure after geminiPost's own retries —
      // try the next model rather than failing outright.
      lastError = Exception('Network error talking to Gemini: $e');
      continue;
    }

    if (response.statusCode == 200) {
      final jsonBody = jsonDecode(response.body);
      final text =
          jsonBody['candidates']?[0]?['content']?['parts']?[0]?['text']
                  as String? ??
              '';
      if (text.trim().isNotEmpty) return text;
      lastError = Exception('Gemini returned an empty response.');
      continue;
    }

    if (response.statusCode == 429) {
      if (isDailyLimit(response.body)) {
        throw Exception(geminiBusyMessage(429, response.body));
      }
      onWait?.call('Rate limited — switching to next model...');
      lastError = Exception(geminiBusyMessage(429, response.body));
      continue;
    }

    if (response.statusCode == 404 ||
        response.statusCode == 400 ||
        response.statusCode == 503) {
      onWait?.call('Switching to next model...');
      lastError = Exception('Gemini error ${response.statusCode}: ${response.body}');
      continue;
    }

    throw Exception('Gemini error ${response.statusCode}: ${response.body}');
  }

  throw lastError ?? StateError('All models in the fallback chain were exhausted.');
}
