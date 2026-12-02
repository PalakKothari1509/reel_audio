import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'characters.dart';
import 'content_ideas.dart';
import 'content_library_service.dart';
import 'reel_prompt_generator.dart';

class ContentIdeaPromptScreen extends StatefulWidget {
  final ContentIdea idea;

  const ContentIdeaPromptScreen({super.key, required this.idea});

  @override
  State<ContentIdeaPromptScreen> createState() =>
      _ContentIdeaPromptScreenState();
}

class _ContentIdeaPromptScreenState extends State<ContentIdeaPromptScreen> {
  final TextEditingController _promptController = TextEditingController();
  final ReelPromptGenerator _promptGenerator = ReelPromptGenerator();
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _generatePrompt();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _generatePrompt() async {
    try {
      var source = _fromContentIdea(widget.idea);
      if (widget.idea.sourceType == 'HookIdea') {
        final fullIdea = await ContentLibraryService.instance.getHookIdeaById(
          widget.idea.id,
        );
        if (fullIdea != null) {
          source = fullIdea.copyWith(title: widget.idea.title);
        }
      }

      final prompt = _promptGenerator.generateMasterPrompt(
        idea: source,
        ideaId: widget.idea.id,
        category: widget.idea.category,
      );
      if (!mounted) return;
      setState(() {
        _promptController.text = prompt;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Unable to generate prompt: $error';
        _loading = false;
      });
    }
  }

  HookIdea _fromContentIdea(ContentIdea idea) {
    const characterNames = {
      'ria': 'Ria',
      'rio': 'Rio',
      'cuty': 'Cuty',
      'robot': 'Robot',
      'mumma': 'Mumma',
      'papa': 'Papa',
      'daadi': 'Daadi',
      'teacher': 'Teacher',
    };
    final cast = idea.characterIds
        .map((id) => characterNames[id.toLowerCase()] ?? id)
        .where(kCharacterNames.contains)
        .toList();
    final title = idea.title.trim().isEmpty ? 'Untitled idea' : idea.title;
    final storyDetail = [
      idea.storyDetail.trim(),
      if (idea.notes.trim().isNotEmpty) 'Additional idea notes: ${idea.notes}',
    ].where((detail) => detail.isNotEmpty).join('\n\n');

    return HookIdea(
      id: idea.id,
      category: idea.category,
      title: title,
      cover: title,
      opening: idea.opening,
      problem: idea.problem,
      lesson: idea.lesson,
      postFormat: idea.format,
      caption: idea.caption,
      storyDetail: storyDetail,
      defaultCast: cast.isEmpty ? const ['Ria', 'Rio', 'Cuty'] : cast,
    );
  }

  Future<void> _copyPrompt() async {
    await Clipboard.setData(ClipboardData(text: _promptController.text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Prompt copied successfully'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ready-to-copy prompt')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.idea.title.isEmpty ? 'Untitled idea' : widget.idea.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'ID: ${widget.idea.id}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    )
                  : TextField(
                      controller: _promptController,
                      readOnly: true,
                      expands: true,
                      minLines: null,
                      maxLines: null,
                      textAlignVertical: TextAlignVertical.top,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _loading || _error != null ? null : _copyPrompt,
                icon: const Icon(Icons.copy),
                label: const Text('Copy Prompt'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
