import 'package:cf_watch_dns/theme.dart';
import 'package:cf_watch_dns/widgets/watch_widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('watch button renders large label and handles tap', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildWatchTheme(),
        home: Scaffold(
          body: Center(
            child: WatchButton(
              label: '验证并进入',
              icon: Icons.login_rounded,
              onPressed: () => tapped += 1,
            ),
          ),
        ),
      ),
    );

    expect(find.text('验证并进入'), findsOneWidget);
    await tester.tap(find.text('验证并进入'));
    expect(tapped, 1);
  });
}
