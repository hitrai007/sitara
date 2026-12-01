import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme.dart';
import '../../core/time_format.dart';
import '../../data/models.dart';
import '../../state/profile.dart';
import '../../widgets/common.dart';

/// Birth details, as entered in one short form. Used to edit your own details and to add someone
/// else. No reveals here: this is the quick path.
class BirthDetails {
  BirthDetails({required this.name, required this.dob, required this.timeKnown, this.time, this.place});
  final String name;
  final DateTime dob;
  final bool timeKnown;
  final TimeOfDay? time;
  final Place? place;
}

/// Opens the form as a full-screen page. Returns null if the user backs out.
Future<BirthDetails?> openDetailsForm(
  BuildContext context, {
  required String title,
  BirthDetails? initial,
  bool askName = false,
  bool showConsent = false,
  String saveLabel = 'Save',
}) {
  return Navigator.of(context).push<BirthDetails>(calmRoute(
    _DetailsForm(title: title, initial: initial, askName: askName, showConsent: showConsent, saveLabel: saveLabel),
    duration: SitaraMotion.calm,
  ));
}

class _DetailsForm extends StatefulWidget {
  const _DetailsForm({
    required this.title,
    required this.initial,
    required this.askName,
    required this.showConsent,
    required this.saveLabel,
  });
  final String title;
  final BirthDetails? initial;
  final bool askName;
  final bool showConsent;
  final String saveLabel;

  @override
  State<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends State<_DetailsForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late DateTime _dob = widget.initial?.dob ?? DateTime(1995, 1, 15);
  late bool _timeKnown = widget.initial?.timeKnown ?? true;
  late TimeOfDay _time = widget.initial?.time ?? const TimeOfDay(hour: 7, minute: 30);
  late Place? _place = widget.initial?.place;
  final _search = TextEditingController();
  List<Place> _cities = const [];

  @override
  void initState() {
    super.initState();
    ProfileScope.read(context).repo.cities().then((c) {
      if (mounted) setState(() => _cities = c);
    });
  }

  @override
  void dispose() {
    _name.dispose();
    _search.dispose();
    super.dispose();
  }

  bool get _valid => (!widget.askName || _name.text.trim().isNotEmpty) && _place != null;

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(top: 28, bottom: 10),
        child: Text(t.toUpperCase(), style: SitaraType.label(11)),
      );

  Widget _wheel(Widget picker) => SizedBox(
        height: 160,
        child: CupertinoTheme(
          data: CupertinoThemeData(textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: SitaraType.display(20))),
          child: picker,
        ),
      );

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final q = _search.text.trim().toLowerCase();
    final matches = q.isEmpty ? const <Place>[] : _cities.where((c) => c.name.toLowerCase().contains(q)).take(6).toList();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 28, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, color: SitaraColors.muted),
                    tooltip: 'Close',
                  ),
                  const SizedBox(width: 4),
                  Expanded(child: Text(widget.title, style: SitaraType.display(22))),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                children: [
                  if (widget.askName) ...[
                    _label('Name'),
                    TextField(
                      controller: _name,
                      textCapitalization: TextCapitalization.words,
                      onChanged: (_) => setState(() {}),
                      style: SitaraType.display(24),
                      decoration: InputDecoration(
                        hintText: 'Their first name',
                        hintStyle: SitaraType.display(24, color: SitaraColors.paperDeep),
                      ),
                    ),
                  ],
                  _label('Date of birth'),
                  _wheel(CupertinoDatePicker(
                    mode: CupertinoDatePickerMode.date,
                    dateOrder: DatePickerDateOrder.dmy,
                    initialDateTime: _dob,
                    minimumDate: DateTime(1920),
                    maximumDate: DateTime(now.year, now.month, now.day),
                    onDateTimeChanged: (d) => setState(() => _dob = d),
                  )),
                  _label('Time of birth'),
                  if (_timeKnown)
                    _wheel(CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.time,
                      initialDateTime: DateTime(2000, 1, 1, _time.hour, _time.minute),
                      onDateTimeChanged: (d) => setState(() => _time = TimeOfDay(hour: d.hour, minute: d.minute)),
                    ))
                  else
                    Text('Not known. The reading uses a wider window.', style: SitaraType.body(15)),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QuietButton(
                      label: _timeKnown ? "I don't know the time" : 'I know the time',
                      color: SitaraColors.dusk,
                      onPressed: () => setState(() => _timeKnown = !_timeKnown),
                    ),
                  ),
                  _label('Place of birth'),
                  if (_place != null)
                    Row(
                      children: [
                        Expanded(child: Text(_place!.name, style: SitaraType.body(16, color: SitaraColors.ink))),
                        QuietButton(label: 'Change', onPressed: () => setState(() => _place = null)),
                      ],
                    )
                  else ...[
                    TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      style: SitaraType.body(16, color: SitaraColors.ink),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search_rounded, color: SitaraColors.muted),
                        hintText: 'Search a city',
                        hintStyle: SitaraType.body(16, color: SitaraColors.muted),
                        filled: true,
                        fillColor: SitaraColors.paperDeep.withValues(alpha: 0.6),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                      ),
                    ),
                    for (final c in matches)
                      ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(c.name, style: SitaraType.body(15, color: SitaraColors.ink)),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          FocusScope.of(context).unfocus();
                          setState(() {
                            _place = c;
                            _search.clear();
                          });
                        },
                      ),
                  ],
                  if (widget.showConsent) ...[
                    const SizedBox(height: 24),
                    // DPDP: adding someone else's birth details needs their say-so.
                    Text(
                      'Only add someone who is happy for you to. Their details stay private, '
                      'on this phone, and are used only to write their readings.',
                      style: SitaraType.body(12.5, color: SitaraColors.muted, height: 1.45),
                    ),
                  ],
                ],
              ),
            ),
            // Hidden while the keyboard is open, so it never covers the city results.
            if (MediaQuery.viewInsetsOf(context).bottom == 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
              child: SitaraButton(
                label: widget.saveLabel,
                onPressed: _valid
                    ? () => Navigator.of(context).pop(BirthDetails(
                          name: _name.text.trim(),
                          dob: _dob,
                          timeKnown: _timeKnown,
                          time: _timeKnown ? _time : null,
                          place: _place,
                        ))
                    : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Born 15 January 1995, 7:30am, Mumbai" for the Why this section.
String describeBirth(DateTime dob, TimeOfDay? time, bool timeKnown, Place? place) {
  final parts = <String>['born ${formatBirthDate(dob)}'];
  if (timeKnown && time != null) {
    final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final m = time.minute == 0 ? '' : ':${time.minute.toString().padLeft(2, '0')}';
    parts.add('$h$m${time.hour < 12 ? 'am' : 'pm'}');
  } else {
    parts.add('time not known');
  }
  if (place != null) parts.add(place.name.split(', ').first);
  return parts.join(', ');
}
