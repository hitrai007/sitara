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
    expect(find.text('When should your note come?'), findsOneWidget);
    expect(find.text('7am'), findsOneWidget);
    // One step down the wheel is 7:15am.
    await tester.drag(find.byType(ListWheelScrollView), const Offset(0, -52));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(LocalStore.instance.dailyNoteMinutes, 435);
    // Without Firebase in the build there is nothing to pause.
    expect(find.text('Pause daily notes'), findsNothing);
  });
}
