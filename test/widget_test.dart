import 'package:flutter_test/flutter_test.dart';
import 'package:ynt_subtitle_studio/main.dart';

void main() {
  testWidgets('shows the YNT Subtitle Studio home screen', (tester) async {
    await tester.pumpWidget(const YntSubtitleStudioApp());

    expect(find.text('YNT Subtitle Studio'), findsOneWidget);
    expect(find.text('Audio to English Subtitles'), findsOneWidget);
    expect(find.text('Select audio file'), findsOneWidget);
  });
}
