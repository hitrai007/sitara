import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sitara/features/home/home_widgets.dart';
import 'package:sitara/widgets/common.dart';

void main() {
  testWidgets('a long time span stays on one line in a narrow space (16 Dec 2026)', (t) async {
    await t.pumpWidget(const MaterialApp(
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(width: 200, child: OneLineTime('11:35am to 12:30pm', style: TextStyle(fontSize: 38))),
      ),
    ));
    final text = t.renderObject<RenderParagraph>(find.text('11:35am to 12:30pm'));
    expect(text.maxLines, 1);
    expect(t.getSize(find.byType(OneLineTime)).width, lessThanOrEqualTo(200));
    expect(t.takeException(), isNull);
  });

  test('a time span inside a sentence never splits across lines', () {
    final spans = timeSpans('My clearest hour today: 11:35am to 12:30pm.', const TextStyle());
    final time = spans.whereType<TextSpan>().firstWhere((s) => s.text!.contains('11:35am'));
    expect(time.text, '11:35am\u00A0to\u00A012:30pm');
  });
}
