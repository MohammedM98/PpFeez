import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ppfeez_mobile/main.dart';

void main() {
  testWidgets('app starts right-to-left in Arabic', (tester) async {
    await tester.pumpWidget(const PpFeezApp());
    await tester.pumpAndSettle();
    final ctx = tester.element(find.text('قيد البناء'));
    expect(Directionality.of(ctx), TextDirection.rtl);
  });
}
