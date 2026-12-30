import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/errors.dart';
import '../../../core/formatters.dart';
import '../data/organizer_repository.dart';
import '../domain/organizer_models.dart';

/// Four steps: basics → venue → events → review. Pops the new tournament id.
class CreateTournamentPage extends StatefulWidget {
  const CreateTournamentPage({super.key});

  static Future<String?> open(BuildContext context) =>
      Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const CreateTournamentPage()));

  @override
  State<CreateTournamentPage> createState() => _CreateTournamentPageState();
}

class _CreateTournamentPageState extends State<CreateTournamentPage> {
  int _step = 0;
  String? _error;
  bool _saving = false;

  // basics
  final _name = TextEditingController();
  final _desc = TextEditingController();
  late DateTime _start = _today().add(const Duration(days: 14));
  late DateTime _end = _start;
  late DateTime _deadline = _start.subtract(const Duration(days: 1));
  bool _unlisted = false;

  // venue
  List<VenueOption> _venues = const [];
  String? _venueId; // null = new venue
  final _vName = TextEditingController();
  final _vAddress = TextEditingController();
  final _vPincode = TextEditingController();
  final _vCoords = TextEditingController();
  final _vOtherCity = TextEditingController();
  String _vCity = 'Pune';
  int _vCourts = 4;

  // events
  final _events = <EventDraft>[];

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void initState() {
    super.initState();
    context.read<OrganizerRepository>().myVenues().then((v) {
      if (mounted) setState(() { _venues = v; _venueId = v.isEmpty ? null : v.first.id; });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    for (final c in [_name, _desc, _vName, _vAddress, _vPincode, _vCoords, _vOtherCity]) {
      c.dispose();
    }
    super.dispose();
  }

  VenueDraft? get _newVenue {
    if (_venueId != null) return null;
    final city = _vCity == 'Other' ? _vOtherCity.text.trim() : _vCity;
    final coords = parseCoordinates(_vCoords.text) ?? cityCentres[city];
    if (_vName.text.trim().length < 2 || city.isEmpty || coords == null) return null;
    return VenueDraft(name: _vName.text, city: city, address: _vAddress.text, pincode: _vPincode.text, courts: _vCourts,
        lat: coords.$1, lng: coords.$2);
  }

  TournamentDraft get _draft => TournamentDraft(
        name: _name.text, description: _desc.text, startDate: _start, endDate: _end, deadline: _deadline,
        venueId: _venueId, newVenue: _newVenue, events: List.of(_events), unlisted: _unlisted);

  String? _checkStep(int step) {
    switch (step) {
      case 0:
        if (_name.text.trim().length < 3) return 'Give the tournament a name (at least 3 letters).';
        if (_start.isBefore(_today())) return 'The start date is in the past.';
        if (_end.isBefore(_start)) return 'The end date is before the start date.';
        if (_deadline.isAfter(_start)) return 'Registration must close on or before the start date.';
        return null;
      case 1:
        if (_venueId != null) return null;
        if (_vName.text.trim().length < 2) return 'Enter the venue name.';
        if (_vCoords.text.trim().isNotEmpty && parseCoordinates(_vCoords.text) == null) {
          return 'Coordinates look wrong. Paste them like 18.5513, 73.9466.';
        }
        if (_vCity == 'Other' && _vOtherCity.text.trim().isEmpty) return 'Enter the city.';
        if (_vCity == 'Other' && parseCoordinates(_vCoords.text) == null) {
          return 'For other cities, paste the venue coordinates so players nearby can find it.';
        }
        return null;
      case 2:
        return _events.isEmpty ? 'Add at least one event.' : _draft.problem;
      default:
        return _draft.problem;
    }
  }

  void _next() {
    final problem = _checkStep(_step);
    setState(() => _error = problem);
    if (problem == null && _step < 3) setState(() => _step++);
  }

  Future<void> _create() async {
    final problem = _draft.problem;
    if (problem != null) return setState(() => _error = problem);
    setState(() { _saving = true; _error = null; });
    try {
      final id = await context.read<OrganizerRepository>().createTournament(_draft);
      if (mounted) Navigator.of(context).pop(id);
    } catch (e) {
      if (mounted) setState(() { _saving = false; _error = friendlyError(e); });
    }
  }

  Future<void> _pickDate(DateTime initial, ValueChanged<DateTime> set, {DateTime? first}) async {
    final d = await showDatePicker(
      context: context, initialDate: initial, firstDate: first ?? _today(), lastDate: _today().add(const Duration(days: 730)));
    if (d != null) setState(() => set(d));
  }

  Future<void> _addEvent([int? editIndex]) async {
    final e = await showModalBottomSheet<EventDraft>(
      context: context, isScrollControlled: true, showDragHandle: true,
      builder: (_) => _EventSheet(initial: editIndex == null ? null : _events[editIndex]),
    );
    if (e == null) return;
    setState(() {
      if (editIndex == null) { _events.add(e); } else { _events[editIndex] = e; }
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final df = DateFormat('EEE, d MMM y');
    Widget dateButton(String label, DateTime value, VoidCallback onTap, Key key) => Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: OutlinedButton(
            key: key,
            onPressed: onTap,
            style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), alignment: Alignment.centerLeft),
            child: Row(children: [Text('$label: ', style: theme.textTheme.bodySmall), Text(df.format(value))]),
          ),
        );

    final steps = <Step>[
      Step(
        title: const Text('Basics'),
        isActive: _step >= 0,
        state: _step > 0 ? StepState.complete : StepState.indexed,
        content: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(key: const Key('t-name'), controller: _name, textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Tournament name', hintText: 'Kharadi Smash Open 2027', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          TextField(controller: _desc, maxLines: 3, minLines: 2,
              decoration: const InputDecoration(labelText: 'Description (optional)', hintText: 'Shuttles provided, prizes for winners…', border: OutlineInputBorder())),
          const SizedBox(height: 12),
          dateButton('Starts', _start, () => _pickDate(_start, (d) {
                _start = d;
                if (_end.isBefore(d)) _end = d;
                if (_deadline.isAfter(d)) _deadline = d.subtract(const Duration(days: 1));
              }), const Key('t-start')),
          dateButton('Ends', _end, () => _pickDate(_end, (d) => _end = d, first: _start), const Key('t-end')),
          dateButton('Registration closes', _deadline, () => _pickDate(_deadline, (d) => _deadline = d), const Key('t-deadline')),
          Text('Closes at 11:59 pm India time on that day.', style: theme.textTheme.bodySmall),
          SwitchListTile(
            contentPadding: EdgeInsets.zero, value: _unlisted, onChanged: (v) => setState(() => _unlisted = v),
            title: const Text('Unlisted'), subtitle: const Text("Only people with the link can find it; it won't appear near me."),
          ),
        ]),
      ),
      Step(
        title: const Text('Venue'),
        isActive: _step >= 1,
        state: _step > 1 ? StepState.complete : StepState.indexed,
        content: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (final v in _venues)
            RadioListTile<String?>(value: v.id, groupValue: _venueId, onChanged: (x) => setState(() => _venueId = x),
                title: Text(v.name), subtitle: Text('${v.city}${v.courts != null ? ' · ${v.courts} courts' : ''}'), contentPadding: EdgeInsets.zero),
          if (_venues.isNotEmpty)
            RadioListTile<String?>(value: null, groupValue: _venueId, onChanged: (x) => setState(() => _venueId = null),
                title: const Text('Add a new venue'), contentPadding: EdgeInsets.zero),
          if (_venueId == null) ...[
            const SizedBox(height: 8),
            TextField(key: const Key('v-name'), controller: _vName, textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Venue name', hintText: 'Kharadi Sports Hub', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            TextField(controller: _vAddress, decoration: const InputDecoration(labelText: 'Address (optional)', border: OutlineInputBorder())),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  key: const Key('v-city'),
                  value: _vCity,
                  decoration: const InputDecoration(labelText: 'City', border: OutlineInputBorder()),
                  items: [...cityCentres.keys, 'Other'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (c) => setState(() => _vCity = c ?? _vCity),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 120,
                child: TextField(controller: _vPincode, keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                    decoration: const InputDecoration(labelText: 'PIN code', border: OutlineInputBorder())),
              ),
            ]),
            if (_vCity == 'Other') ...[
              const SizedBox(height: 12),
              TextField(controller: _vOtherCity, decoration: const InputDecoration(labelText: 'City name', border: OutlineInputBorder())),
            ],
            const SizedBox(height: 12),
            Row(children: [
              const Expanded(child: Text('Courts')),
              IconButton.outlined(onPressed: _vCourts > 1 ? () => setState(() => _vCourts--) : null, icon: const Icon(Icons.remove)),
              SizedBox(width: 44, child: Text('$_vCourts', key: const Key('v-courts'), textAlign: TextAlign.center, style: theme.textTheme.titleLarge)),
              IconButton.outlined(onPressed: _vCourts < 40 ? () => setState(() => _vCourts++) : null, icon: const Icon(Icons.add)),
            ]),
            const SizedBox(height: 12),
            TextField(key: const Key('v-coords'), controller: _vCoords,
                decoration: const InputDecoration(labelText: 'Exact location (optional)', hintText: '18.5513, 73.9466', border: OutlineInputBorder())),
            const SizedBox(height: 4),
            Text('In Google Maps, long-press the venue and copy the two numbers. Without them we use the city centre, '
                'so distances shown to players are approximate.', style: theme.textTheme.bodySmall),
          ],
        ]),
      ),
      Step(
        title: const Text('Events'),
        isActive: _step >= 2,
        state: _step > 2 ? StepState.complete : StepState.indexed,
        content: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (_events.isEmpty) const Text('Add each category you will run, e.g. Men\'s Singles, Mixed Doubles.'),
          for (final (i, e) in _events.indexed)
            Card(
              child: ListTile(
                key: Key('event-$i'),
                title: Text(e.name),
                subtitle: Text([
                  e.format == 'round_robin' ? 'Round robin' : 'Knockout',
                  e.scoringPreset, '${e.maxEntries} ${e.isDoubles ? 'pairs' : 'players'}',
                  e.feeRupees == 0 ? 'Free' : '${formatFee(e.feePaise)} ${e.isDoubles ? 'per pair' : 'per player'}',
                  if (e.ageGroup != 'Open (any age)') e.ageGroup,
                ].join(' · ')),
                onTap: () => _addEvent(i),
                trailing: IconButton(tooltip: 'Remove', icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _events.removeAt(i))),
              ),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(key: const Key('add-event'), onPressed: () => _addEvent(), icon: const Icon(Icons.add), label: const Text('Add event')),
        ]),
      ),
      Step(
        title: const Text('Review'),
        isActive: _step >= 3,
        content: _Review(draft: _draft, venueLabel: _venueId == null
            ? '${_vName.text.trim()}, ${_vCity == 'Other' ? _vOtherCity.text.trim() : _vCity} · $_vCourts courts'
            : _venues.firstWhere((v) => v.id == _venueId).name),
      ),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('New tournament')),
      body: Stepper(
        currentStep: _step,
        onStepTapped: (i) => i < _step ? setState(() { _step = i; _error = null; }) : null,
        onStepContinue: _step == 3 ? (_saving ? null : _create) : _next,
        onStepCancel: _step == 0 ? null : () => setState(() { _step--; _error = null; }),
        controlsBuilder: (context, d) => d.stepIndex != _step ? const SizedBox.shrink() : Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 10),
                child: Text(_error!, key: const Key('wizard-error'), style: TextStyle(color: theme.colorScheme.error))),
            Row(children: [
              FilledButton(
                key: Key(_step == 3 ? 'wizard-create' : 'wizard-next'),
                onPressed: d.onStepContinue,
                child: Text(_step == 3 ? (_saving ? 'Creating…' : 'Create as draft') : 'Continue'),
              ),
              const SizedBox(width: 8),
              if (_step > 0) TextButton(onPressed: d.onStepCancel, child: const Text('Back')),
            ]),
          ]),
        ),
        steps: steps,
      ),
    );
  }
}

class _Review extends StatelessWidget {
  const _Review({required this.draft, required this.venueLabel});
  final TournamentDraft draft;
  final String venueLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paid = draft.events.any((e) => e.feeRupees > 0);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(draft.name, style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
      Text('${formatDateRange(draft.startDate, draft.endDate)} · $venueLabel'),
      Text('Registration closes ${DateFormat('d MMM').format(draft.deadline)}, 11:59 pm${draft.unlisted ? ' · Unlisted' : ''}'),
      const SizedBox(height: 10),
      for (final e in draft.events) Text('• ${e.name}: ${e.feeRupees == 0 ? 'Free' : formatFee(e.feePaise)}, up to ${e.maxEntries}'),
      const SizedBox(height: 12),
      Text('It is saved as a draft: players can\'t see it until you open registration.', style: theme.textTheme.bodySmall),
      if (paid)
        Text('Paid events need verified payout details before registration opens.', style: theme.textTheme.bodySmall),
    ]);
  }
}

class _EventSheet extends StatefulWidget {
  const _EventSheet({this.initial});
  final EventDraft? initial;

  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  late String _cat = widget.initial?.category ?? 'MS';
  late final _name = TextEditingController(text: widget.initial?.name ?? "${categories['MS']!.$1} Open");
  late bool _nameEdited = widget.initial != null;
  late String _format = widget.initial?.format ?? 'knockout';
  late String _scoring = widget.initial?.scoringPreset ?? '3x15';
  late int _max = widget.initial?.maxEntries ?? 16;
  late final _fee = TextEditingController(text: '${widget.initial?.feeRupees ?? 0}');
  late String _age = widget.initial?.ageGroup ?? 'Open (any age)';

  @override
  void dispose() {
    _name.dispose();
    _fee.dispose();
    super.dispose();
  }

  void _setCategory(String c) => setState(() {
        _cat = c;
        if (!_nameEdited) {
          final suffix = _age == 'Open (any age)' ? 'Open' : _age.replaceAll('Under ', 'U-');
          _name.text = '${categories[c]!.$1} $suffix';
        }
      });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final doubles = categories[_cat]!.$2 == 2;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Event', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final MapEntry(key: code, value: (label, _)) in categories.entries)
                ChoiceChip(key: Key('cat-$code'), label: Text(label), selected: _cat == code, onSelected: (_) => _setCategory(code)),
            ]),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _age,
              decoration: const InputDecoration(labelText: 'Age group', border: OutlineInputBorder()),
              items: ageGroups.keys.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
              onChanged: (a) {
                _age = a ?? _age;
                _setCategory(_cat);
              },
            ),
            const SizedBox(height: 12),
            TextField(key: const Key('e-name'), controller: _name, onChanged: (_) => _nameEdited = true,
                decoration: const InputDecoration(labelText: 'Event name', border: OutlineInputBorder())),
            const SizedBox(height: 16),
            SegmentedButton<String>(
              segments: const [ButtonSegment(value: 'knockout', label: Text('Knockout')), ButtonSegment(value: 'round_robin', label: Text('Round robin'))],
              selected: {_format},
              onSelectionChanged: (s) => setState(() => _format = s.first),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _scoring, isExpanded: true,
              decoration: const InputDecoration(labelText: 'Scoring', border: OutlineInputBorder()),
              items: scoringPresets.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))).toList(),
              onChanged: (v) => setState(() => _scoring = v ?? _scoring),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<int>(
                  value: _max,
                  decoration: InputDecoration(labelText: doubles ? 'Max pairs' : 'Max players', border: const OutlineInputBorder()),
                  items: const [4, 8, 12, 16, 24, 32, 48, 64].map((n) => DropdownMenuItem(value: n, child: Text('$n'))).toList(),
                  onChanged: (n) => setState(() => _max = n ?? _max),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('e-fee'), controller: _fee, keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
                  decoration: InputDecoration(prefixText: '₹ ', labelText: doubles ? 'Fee per pair' : 'Fee per player', border: const OutlineInputBorder()),
                ),
              ),
            ]),
            const SizedBox(height: 4),
            Text('0 for a free event. A 5% platform fee (plus GST) is deducted from paid entries.', style: theme.textTheme.bodySmall),
            const SizedBox(height: 20),
            FilledButton(
              key: const Key('e-save'),
              onPressed: _name.text.trim().length < 2
                  ? null
                  : () => Navigator.pop(context, EventDraft(category: _cat, name: _name.text.trim(), format: _format, scoringPreset: _scoring,
                      maxEntries: _max, feeRupees: int.tryParse(_fee.text) ?? 0, ageGroup: _age)),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              child: Text(widget.initial == null ? 'Add event' : 'Save event'),
            ),
          ]),
        ),
      ),
    );
  }
}
