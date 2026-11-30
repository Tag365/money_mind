import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:money_mind/features/statements/widgets/amount_field.dart';

void main() {
  final formKey = GlobalKey<FormState>();
  late TextEditingController controller;

  setUp(() => controller = TextEditingController());
  tearDown(() => controller.dispose());

  Future<void> show(WidgetTester tester, {bool allowZero = false}) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Form(
              key: formKey,
              child: AmountField(
                controller: controller,
                color: Colors.red,
                allowZero: allowZero,
              ),
            ),
          ),
        ),
      );

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextFormField), text);
    await tester.pump();
  }

  testWidgets('shows the total only for more than one charge', (tester) async {
    await show(tester);

    await type(tester, '12,50 + 3,00');
    expect(find.text('= 15,50 €'), findsOneWidget);

    await type(tester, '-4,00 - 1,00');
    expect(find.text('= -5,00 €'), findsOneWidget);

    await type(tester, '12,50');
    expect(find.textContaining('='), findsNothing);

    await type(tester, '12 + abc');
    expect(find.textContaining('='), findsNothing);
  });

  testWidgets('fills in digits from the cents like a cash register', (
    tester,
  ) async {
    await show(tester);

    for (final (typed, shown) in [
      ('1', '0,01'),
      ('12', '0,12'),
      ('123', '1,23'),
      ('1,23', '1,23'),
      ('1,234', '12,34'),
      ('12,3', '1,23'),
      ('0,0', ''),
      ('1250+3', '12,50+0,03'),
      ('12,50+', '12,50+'),
      ('-4a', '-0,04'),
    ]) {
      await type(tester, typed);
      expect(controller.text, shown, reason: typed);
    }
  });

  testWidgets('the , and . keys type 00', (tester) async {
    await show(tester);

    await type(tester, '12');
    await type(tester, '0,12,');
    expect(controller.text, '12,00');
    await type(tester, '12,00+5');
    await type(tester, '12,00+0,05.');
    expect(controller.text, '12,00+5,00');
    // Typed on an empty field: just 0.
    await type(tester, '');
    await type(tester, ',');
    expect(controller.text, '');
  });

  testWidgets('accepts only a positive amount', (tester) async {
    await show(tester);

    for (final invalid in ['', '0', '3 - 5', 'abc']) {
      await type(tester, invalid);
      expect(formKey.currentState!.validate(), isFalse, reason: invalid);
    }
    await type(tester, '0,01');
    expect(formKey.currentState!.validate(), isTrue);
  });

  testWidgets('allowZero accepts 0 but still no negative amount', (
    tester,
  ) async {
    await show(tester, allowZero: true);

    // Set as when editing a statement: typing zeros empties the field.
    controller.text = '0,00';
    expect(formKey.currentState!.validate(), isTrue);
    await type(tester, '3 - 5');
    expect(formKey.currentState!.validate(), isFalse);
  });
}
