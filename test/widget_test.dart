import 'package:flutter_test/flutter_test.dart';
import 'package:ynt_subtitle_studio/main.dart';

void main() {
  testWidgets('renders the video and SRT studio', (tester) async {
    await tester.pumpWidget(const YntApp());
    expect(find.text('HK SUBTITLE EDITOR'), findsOneWidget);
    expect(find.text('Watch. Jump. Edit.'), findsOneWidget);
    expect(find.text('Video ရွေးရန်'), findsOneWidget);
    expect(find.text('SRT ဖွင့်ရန်'), findsOneWidget);
  });
}
