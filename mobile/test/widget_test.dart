import 'package:flutter_test/flutter_test.dart';
import 'package:whos_the_pot/src/app.dart';

void main() {
  testWidgets('shows home screen actions', (tester) async {
    await tester.pumpWidget(const WhosThePotApp());

    expect(find.text('Start Table'), findsOneWidget);
    expect(find.text('Join Table'), findsOneWidget);
  });
}
