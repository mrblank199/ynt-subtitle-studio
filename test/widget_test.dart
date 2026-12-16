import 'package:flutter_test/flutter_test.dart';
import 'package:ynt_subtitle_studio/main.dart';

void main() {
  testWidgets('renders the subtitle studio', (tester) async {
    await tester.pumpWidget(const YntApp());
    expect(find.text('YNT SUBTITLE STUDIO'), findsOneWidget);
    expect(find.text('Turn long audio into SRT'), findsOneWidget);
    expect(find.text('အသံဖိုင်ရွေးရန်'), findsOneWidget);
  });
}
