import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neighbr/main.dart';
import 'package:neighbr/model.dart';

void main() {
  test('Private thread only visible to participants until escalated', () {
    final r = samples().firstWhere((r) => r['kind'] == 'Private');
    expect(visible(r, 'a', false), true);
    expect(visible(r, 'b', false), true);
    expect(visible(r, 'c', true), false);
    r['escalated'] = true;
    expect(visible(r, 'c', true), true);
    expect(visible(r, 'd', false), false);
  });
  testWidgets('Report a public issue', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: Board()));
    await t.tap(find.byTooltip('Create'));
    await t.pumpAndSettle();
    await t.tap(find.text('Issue').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField).first, 'Burst pipe');
    await t.tap(find.text('Save'));
    await t.pumpAndSettle();
    expect(find.text('Burst pipe'), findsOneWidget);
  });
  test('Poll options are distinct and non-empty', () {
    expect(parseOptions(' A\nB\nA\n '), ['A', 'B']);
  });
  testWidgets(
    'A household can revise a vote without adding a second response',
    (t) async {
      await t.binding.setSurfaceSize(const Size(800, 1100));
      addTearDown(() => t.binding.setSurfaceSize(null));
      await t.pumpWidget(const MaterialApp(home: Board()));
      await t.tap(find.text('Polls'));
      await t.pumpAndSettle();
      await t.tap(find.text('More shade'));
      await t.pumpAndSettle();
      await t.tap(find.text('New benches'));
      await t.pumpAndSettle();
      expect(find.text('33%'), findsNWidgets(3));
    },
  );
  testWidgets('Event RSVP increases the attending count', (t) async {
    await t.binding.setSurfaceSize(const Size(800, 1100));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(const MaterialApp(home: Board()));
    await t.tap(find.text('Events'));
    await t.pumpAndSettle();
    await t.tap(find.text('Going'));
    await t.pumpAndSettle();
    expect(find.textContaining('3 responses'), findsOneWidget);
  });
}
