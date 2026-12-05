import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sitara/data/repository.dart';
import 'package:sitara/features/settings/note_time_sheet.dart';
import 'package:sitara/services/local_store.dart';
import 'package:sitara/state/profile.dart';

void main() {
  setUp(() async {
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
    await LocalStore.load();
  });

  test('the city label keeps only the first name', () {
    expect(shortCity('Dehradun, Uttarakhand, India'), 'Dehradun');
    expect(shortCity('Pune'), 'Pune');
    expect(shortCity(null), isNull);
  });

  test('every quarter hour, labelled the app way', () {
    expect(noteSlots.length, 96);
    expect(noteTimeLabel(420), '7am');
    expect(noteTimeLabel(19 * 60 + 45), '7:45pm');
    expect(noteTimeLabel(0), '12am');
  });

  testWidgets('the time sheet opens on 7am and saves a new time', (tester) async {
    expect(LocalStore.instance.dailyNoteMinutes, 420);
    final p = ProfileController(MockRepository());
    await tester.pumpWidget(ProfileScope(
      controller: p,
      child: const MaterialApp(home: Scaffold(body: NoteTimeSheet())),
    ));
    await tester.pump();
    expect(find.text('Your daily note'), findsOneWidget);
    expect(find.text('When should it come?'), findsOneWidget);
    // No reading in the test, so the sample note is the fixed example.
    expect(find.text(sampleNoteFallback), findsOneWidget);
    // 7am shows twice: on the wheel and on the sample note's time.
    expect(find.text('7am'), findsNWidgets(2));
    // One step down the wheel is 7:15am.
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -52));
    await tester.pumpAndSettle();
    // The sample note follows the wheel.
    expect(find.text('7:15am'), findsNWidgets(2));
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(LocalStore.instance.dailyNoteMinutes, 435);
    // Without Firebase in the build there is nothing to pause.
    expect(find.text('Pause daily notes'), findsNothing);
  });
}
