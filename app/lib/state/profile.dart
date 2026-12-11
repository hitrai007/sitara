import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repository.dart';
import '../services/auth.dart';
import '../services/local_store.dart';

enum BirthTimeMode { exact, range, unknown }

/// Rough ranges for the "I don't know" path (rules doc: unknown birth time ladder).
enum BirthTimeRange { morning, afternoon, evening, night }

extension BirthTimeRangeLabel on BirthTimeRange {
  String get label => switch (this) {
        BirthTimeRange.morning => 'Morning',
        BirthTimeRange.afternoon => 'Afternoon',
        BirthTimeRange.evening => 'Evening',
        BirthTimeRange.night => 'Night',
      };
  String get hint => switch (this) {
        BirthTimeRange.morning => '6am to noon',
        BirthTimeRange.afternoon => 'Noon to 6pm',
        BirthTimeRange.evening => '6pm to midnight',
        BirthTimeRange.night => 'Midnight to 6am',
      };
}

/// Someone else whose day the user follows (D-list, 2 Dec 2026: "This day is for" sheet, titled "Your people" since 1.0.5).
class Person {
  Person({
    required this.id,
    required this.name,
    required this.dob,
    required this.timeMode,
    this.birthTime,
    this.birthPlace,
    required this.personaId,
    this.currentPlace,
    this.joined = false,
    this.inviteCode,
    this.showOnToday = false,
  });
  final String id;
  Place? currentPlace; // "Where is Riya these days?", defaults to your city
  bool joined; // false: added by you, details on this phone only. true: they joined from your link.
  String? inviteCode; // set once you send them a link
  /// "Shown on your Today screen" (6 Dec 2026): at most two people show in the people space after
  /// your reading, and only they can be named on the good wish card. The first two added start on.
  bool showOnToday;
  String name;
  DateTime dob;
  BirthTimeMode timeMode;
  TimeOfDay? birthTime;
  Place? birthPlace;
  String personaId; // mock wiring; a real chart id later
  bool timeKnown() => timeMode != BirthTimeMode.unknown;

  Json toJson() => {
        'id': id,
        'name': name,
        'dob': dob.toIso8601String(),
        'timeMode': timeMode.name,
        'time': birthTime == null ? null : birthTime!.hour * 60 + birthTime!.minute,
        'birthPlace': birthPlace?.toJson(),
        'currentPlace': currentPlace?.toJson(),
        'personaId': personaId,
        'joined': joined,
        'inviteCode': inviteCode,
        'onToday': showOnToday,
      };

  static Person fromJson(Json j) => Person(
        id: j['id'] as String,
        name: j['name'] as String,
        dob: DateTime.parse(j['dob'] as String),
        timeMode: BirthTimeMode.values.byName(j['timeMode'] as String? ?? 'unknown'),
        birthTime: j['time'] == null ? null : TimeOfDay(hour: (j['time'] as int) ~/ 60, minute: (j['time'] as int) % 60),
        birthPlace: j['birthPlace'] == null ? null : Place.fromJson(j['birthPlace'] as Json),
        currentPlace: j['currentPlace'] == null ? null : Place.fromJson(j['currentPlace'] as Json),
        personaId: j['personaId'] as String,
        joined: j['joined'] as bool? ?? false,
        inviteCode: j['inviteCode'] as String?,
        showOnToday: j['onToday'] as bool? ?? false,
      );
}

/// Everything onboarding collects. Lives in memory for the mock build; nothing leaves the device.
/// TODO: persist on device (encrypted) and sync with anonymous auth if P4 is accepted.
class ProfileController extends ChangeNotifier {
  ProfileController(this.repo, {AuthService? auth}) : auth = auth ?? LocalAuthService();
  final SitaraRepository repo;
  final AuthService auth;

  String name = '';
  DateTime? dob;
  BirthTimeMode timeMode = BirthTimeMode.exact;
  TimeOfDay? birthTime;
  BirthTimeRange? birthRange;
  Place? birthPlace;
  Place? currentPlace;

  /// Set when an invite pre-filled the birth date and place (story 1, 6 Dec 2026): the inviter's
  /// first name, so onboarding can say "From Hitesh's entry". Not saved.
  String? prefilledBy;

  /// Set when the Moon sign is chosen (or picked between two, D43).
  String? moonSign;
  bool moonSignUserPicked = false;

  // Mock wiring
  String? personaId;
  String? mockDate;

  // After the first reading
  bool onboarded = false;
  bool? notificationsAccepted; // null = not asked yet (D30)
  bool soundOn = false; // off by default (D32)

  /// Notification ask: shown at most once per session, retried once on a later visit (D30, 2 Dec 2026).
  /// TODO: persist notifyAsks across launches.
  int notifyAsks = 0;
  bool notifyAskedThisSession = false;

  /// The unknown-birth-time note is said once.
  bool birthTimeNoteShown = false;

  /// Other people whose day the user follows. `activePersonId` null means the user's own day.
  final people = <Person>[];
  String? activePersonId;
  final getSitaraShown = <String>{}; // "Get Sitara" invite seen, once per added person
  String? getSitaraVisibleNow; // keeps it on screen for the rest of the visit it was first seen in
  bool protectPromptShown = false; // one-time sign-in prompt after adding a second person

  /// Debug only: pretend it is this many minutes past midnight in the city, to test time states.
  int? debugMinutes;

  /// The people shown in the people space on Today (at most two, in the order they were added).
  List<Person> get onToday => people.where((f) => f.showOnToday).take(2).toList();

  /// Adds someone, switched on for Today while fewer than two are.
  void addPerson(Person f) {
    f.showOnToday = people.where((x) => x.showOnToday).length < 2;
    people.add(f);
  }

  Person? get activePerson =>
      activePersonId == null ? null : people.where((p) => p.id == activePersonId).firstOrNull;

  /// Fake-door taps and "notify me" sign-ups (D3, D40). TODO: send to analytics.
  final fakeDoorTaps = <String, int>{};
  final fakeDoorNotify = <String>{};
  /// The follow-up answer per fake door, e.g. 'A move'. Names typed for compatibility are not stored.
  final fakeDoorAnswers = <String, String>{};

  void update(void Function(ProfileController p) change) {
    change(this);
    notifyListeners();
    save();
  }

  /// The profile and friends are kept on this phone (v0.7.0), so the app opens straight to the day
  /// and a friend's join can land on a later launch. Nothing here is sent anywhere.
  void save() {
    if (!onboarded) return;
    LocalStore.instance.saveProfile({
      'name': name,
      'dob': dob?.toIso8601String(),
      'timeMode': timeMode.name,
      'time': birthTime == null ? null : birthTime!.hour * 60 + birthTime!.minute,
      'birthRange': birthRange?.name,
      'birthPlace': birthPlace?.toJson(),
      'currentPlace': currentPlace?.toJson(),
      'moonSign': moonSign,
      'personaId': personaId,
      'notificationsAccepted': notificationsAccepted,
      'soundOn': soundOn,
      'people': [for (final x in people) x.toJson()],
      'getSitaraShown': getSitaraShown.toList(),
    });
  }

  /// Restore a saved profile. Returns true when there was one.
  bool restore() {
    final j = LocalStore.instance.loadProfile();
    if (j == null) return false;
    try {
      name = j['name'] as String? ?? '';
      dob = j['dob'] == null ? null : DateTime.parse(j['dob'] as String);
      timeMode = BirthTimeMode.values.byName(j['timeMode'] as String? ?? 'exact');
      final t = j['time'] as int?;
      birthTime = t == null ? null : TimeOfDay(hour: t ~/ 60, minute: t % 60);
      birthRange = j['birthRange'] == null ? null : BirthTimeRange.values.byName(j['birthRange'] as String);
      birthPlace = j['birthPlace'] == null ? null : Place.fromJson(j['birthPlace'] as Json);
      currentPlace = j['currentPlace'] == null ? null : Place.fromJson(j['currentPlace'] as Json);
      moonSign = j['moonSign'] as String?;
      personaId = j['personaId'] as String?;
      notificationsAccepted = j['notificationsAccepted'] as bool?;
      soundOn = j['soundOn'] as bool? ?? false;
      final saved = (j['people'] as List? ?? const []).cast<Json>();
      people
        ..clear()
        ..addAll([for (final x in saved) Person.fromJson(x)]);
      // Saved before "Shown on your Today screen" existed (6 Dec 2026): the first two start on.
      if (saved.isNotEmpty && saved.every((x) => !x.containsKey('onToday'))) {
        for (final f in people.take(2)) {
          f.showOnToday = true;
        }
      }
      getSitaraShown.addAll(((j['getSitaraShown'] as List?) ?? const []).cast<String>());
      onboarded = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  bool get timeKnown => timeMode != BirthTimeMode.unknown;

  /// After "Delete my data": back to a blank profile, as on a new install.
  void reset() {
    name = '';
    dob = null;
    timeMode = BirthTimeMode.exact;
    birthTime = null;
    birthRange = null;
    birthPlace = null;
    currentPlace = null;
    moonSign = null;
    moonSignUserPicked = false;
    personaId = null;
    mockDate = null;
    onboarded = false;
    notificationsAccepted = null;
    soundOn = false;
    notifyAsks = 0;
    notifyAskedThisSession = false;
    birthTimeNoteShown = false;
    people.clear();
    activePersonId = null;
    getSitaraShown.clear();
    getSitaraVisibleNow = null;
    protectPromptShown = false;
    debugMinutes = null;
    fakeDoorTaps.clear();
    fakeDoorNotify.clear();
    fakeDoorAnswers.clear();
    notifyListeners();
  }
}

class ProfileScope extends InheritedNotifier<ProfileController> {
  const ProfileScope({super.key, required ProfileController controller, required super.child})
      : super(notifier: controller);

  static ProfileController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProfileScope>()!.notifier!;

  static ProfileController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ProfileScope>()!.notifier!;
}
