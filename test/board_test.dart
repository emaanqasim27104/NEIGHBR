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
}
