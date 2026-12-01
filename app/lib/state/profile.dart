import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repository.dart';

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

/// Everything onboarding collects. Lives in memory for the mock build; nothing leaves the device.
/// TODO: persist on device (encrypted) and sync with anonymous auth if P4 is accepted.
class ProfileController extends ChangeNotifier {
  ProfileController(this.repo);
  final SitaraRepository repo;

  String name = '';
  DateTime? dob;
  BirthTimeMode timeMode = BirthTimeMode.exact;
  TimeOfDay? birthTime;
  BirthTimeRange? birthRange;
  Place? birthPlace;
  Place? currentPlace;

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

  /// Fake-door taps and "notify me" sign-ups (D3, D40). TODO: send to analytics.
  final fakeDoorTaps = <String, int>{};
  final fakeDoorNotify = <String>{};
  /// The follow-up answer per fake door, e.g. 'A move'. Names typed for compatibility are not stored.
  final fakeDoorAnswers = <String, String>{};

  void update(void Function(ProfileController p) change) {
    change(this);
    notifyListeners();
  }

  bool get timeKnown => timeMode != BirthTimeMode.unknown;
}

class ProfileScope extends InheritedNotifier<ProfileController> {
  const ProfileScope({super.key, required ProfileController controller, required super.child})
      : super(notifier: controller);

  static ProfileController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ProfileScope>()!.notifier!;

  static ProfileController read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ProfileScope>()!.notifier!;
}
