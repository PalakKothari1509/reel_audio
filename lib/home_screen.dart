// HomeScreen - the dashboard for Fun Learning With Palak Content Studio.
//
// A simple task-oriented navigation hub: one primary action to start a reel,
// plus the places you go to manage ideas and see what you have made.

import 'package:flutter/material.dart';

import 'theme.dart';

typedef NavCallback = void Function();
typedef CreateCallback = void Function(String? ideaId);

class ContentStudioHome extends StatefulWidget {
  final CreateCallback onCreateReel;
  final NavCallback onSettings;

  final NavCallback? onContentLibrary;
  final NavCallback? onInstagramWorkflows;
  final NavCallback? onAddNewIdea;
  final CreateCallback? onCreateContent;

  /// Legacy support — if provided, these appear as additional Create options.
  /// `onImagePrompt` now opens the Worksheet Prompt Generator (the dashboard
  /// card that used to say "Image"); the name is kept for backward
  /// compatibility with existing wiring in `main.dart`.
  final NavCallback? onImagePrompt;
  final NavCallback? onCarouselPrompts;

  final NavCallback? onPromoComments;

  const ContentStudioHome({
    super.key,
    required this.onCreateReel,
    required this.onSettings,
    this.onContentLibrary,
    this.onInstagramWorkflows,
    this.onAddNewIdea,
    this.onCreateContent,
    this.onImagePrompt,
    this.onCarouselPrompts,
    this.onPromoComments,
  });

  @override
  State<ContentStudioHome> createState() => _ContentStudioHomeState();
}

class _ContentStudioHomeState extends State<ContentStudioHome> {
  @override
  Widget build(BuildContext context) {
    final createActions = <Widget>[
      _PrimaryAction(
        icon: Icons.auto_awesome,
        title: 'Reel',
        subtitle: 'Generate story, script, and video prompts',
        onTap: () {
          final cb = widget.onCreateContent ?? widget.onCreateReel;
          cb(null);
        },
      ),
    ];

    if (widget.onAddNewIdea != null) {
      createActions.addAll([
        const SizedBox(height: 10),
        _PrimaryAction(
          icon: Icons.add,
          title: 'Add Idea',
          subtitle: 'Add a new idea to your library',
          onTap: widget.onAddNewIdea!,
        ),
      ]);
    }
    if (widget.onImagePrompt != null) {
      createActions.addAll([
        const SizedBox(height: 10),
        _PrimaryAction(
          icon: Icons.image_outlined,
          title: 'Worksheet Prompt Generator',
          subtitle: 'Colour, convert or improve a worksheet into a branded prompt',
          onTap: widget.onImagePrompt!,
        ),
      ]);
    }
    if (widget.onCarouselPrompts != null) {
      createActions.addAll([
        const SizedBox(height: 10),
        _PrimaryAction(
          icon: Icons.view_carousel_outlined,
          title: 'Carousel',
          subtitle: 'Slide prompts for a carousel post',
          onTap: widget.onCarouselPrompts!,
        ),
      ]);
    }

    final goToActions = <Widget>[
    ];

    if (widget.onContentLibrary != null) {
      goToActions.addAll([
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.library_books,
          iconColor: AppColors.primary,
          title: 'Content Library',
          subtitle: 'Browse ideas and copy ready-to-use prompts',
          onTap: widget.onContentLibrary!,
        ),
      ]);
    }

    if (widget.onInstagramWorkflows != null) {
      goToActions.addAll([
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.insights_outlined,
          iconColor: AppColors.primary,
          title: 'Instagram',
          subtitle: 'Reels, carousels, captions, hashtags',
          onTap: widget.onInstagramWorkflows!,
        ),
      ]);
    }

    if (widget.onPromoComments != null) {
      goToActions.addAll([
        const SizedBox(height: 10),
        _NavCard(
          icon: Icons.forum_outlined,
          iconColor: AppColors.primary,
          title: 'Comments',
          subtitle: 'Reusable profile replies',
          onTap: widget.onPromoComments!,
        ),
      ]);
    }

    final children = <Widget>[
      const Text(
        'Good morning, Palak!',
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: AppColors.text,
        ),
      ),
      const SizedBox(height: 4),
      const Text('What would you like to create today?', style: AppText.hint),
      const SizedBox(height: 24),
      const Text('Create', style: AppText.section),
      const SizedBox(height: 12),
      ...createActions,
      const SizedBox(height: 24),
      const Text('Go to', style: AppText.section),
      const SizedBox(height: 12),
      ...goToActions,
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Fun Learning With Palak'),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: widget.onSettings,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _PrimaryAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.accent),
            gradient: LinearGradient(
              colors: [AppColors.accent, AppColors.surface],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 28, color: AppColors.surface),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.screenTitle.copyWith(fontSize: 18),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppText.hint),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _NavCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 24, color: AppColors.text),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppText.screenTitle.copyWith(fontSize: 17),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppText.hint),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textFaint),
            ],
          ),
        ),
      ),
    );
  }
}
