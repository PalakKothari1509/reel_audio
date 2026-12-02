import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reel_audio/home_screen.dart';

void main() {
  testWidgets('home screen shows and opens Content Library', (tester) async {
    var contentLibraryOpened = false;

    await tester.pumpWidget(
      MaterialApp(
        home: ContentStudioHome(
          onCreateReel: (_) {},
          onSettings: () {},
          onContentLibrary: () => contentLibraryOpened = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Content Library'), findsOneWidget);
    await tester.tap(find.text('Content Library'));
    expect(contentLibraryOpened, isTrue);
  });
}
