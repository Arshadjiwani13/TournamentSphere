import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../../../core/formatters.dart';
import '../../tournaments/domain/tournament_details.dart';
import '../data/registration_repository.dart';
import '../domain/registration.dart';

/// Confirms an entry (and finds the partner for doubles). Pops the created entry.
class RegisterSheet extends StatefulWidget {
  const RegisterSheet({super.key, required this.event, required this.tournamentName});
  final EventInfo event;
  final String tournamentName;

  @override
  State<RegisterSheet> createState() => _RegisterSheetState();
}

class _RegisterSheetState extends State<RegisterSheet> {
  final _phone = TextEditingController();
  PartnerCandidate? _partner;
  bool _looking = false;
  bool _submitting = false;
  String? _lookupMsg;
  String? _error;

  static final _mobile = RegExp(r'^[6-9]\d{9}$');

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    setState(() { _looking = true; _lookupMsg = null; _partner = null; _error = null; });
    try {
      final p = await context.read<RegistrationRepository>().findPartner(_phone.text);
      setState(() {
        _partner = p;
        _lookupMsg = p == null ? 'No player with that number yet. Ask them to sign in to TournamentSphere once, then try again.' : null;
      });
    } catch (e) {
      setState(() => _lookupMsg = friendlyError(e));
    } finally {
      if (mounted) setState(() => _looking = false);
    }
  }

  Future<void> _submit() async {
    setState(() { _submitting = true; _error = null; });
    try {
      final entry = await context.read<RegistrationRepository>().register(widget.event.id, partnerId: _partner?.id);
      if (mounted) Navigator.pop(context, entry);
    } catch (e) {
      if (mounted) setState(() { _submitting = false; _error = friendlyError(e); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ev = widget.event;
    final paid = ev.feePaise > 0;
    final ready = !ev.isDoubles || _partner != null;
    final cta = ev.isFull
        ? 'Join the waitlist'
        : paid ? 'Register and pay ${formatFee(ev.feePaise)}' : 'Register (free)';

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(ev.name, style: theme.textTheme.titleLarge),
              Text(widget.tournamentName, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              _Line(Icons.payments_outlined, paid ? '${formatFee(ev.feePaise)} entry fee per ${ev.isDoubles ? 'pair' : 'player'}' : 'Free entry'),
              if (ev.scoringLabel != null) _Line(Icons.sports_tennis, ev.scoringLabel!),
              if (ev.ageLabel != null) _Line(Icons.cake_outlined, ev.ageLabel!),
              if (ev.genderRule == 'mixed') const _Line(Icons.wc, 'Mixed doubles: one man and one woman'),
              if (ev.isFull)
                const _Line(Icons.hourglass_empty, "This event is full. Join the waitlist and you'll be offered a spot if one opens.")
              else if (paid)
                const _Line(Icons.timer_outlined, 'Your spot is held for 30 minutes while you pay.'),
              if (ev.isDoubles) ...[
                const SizedBox(height: 16),
                Text('Your partner', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: TextField(
                      key: const Key('partner-phone'),
                      controller: _phone,
                      keyboardType: TextInputType.phone,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
                      decoration: const InputDecoration(prefixText: '+91 ', labelText: "Partner's mobile number", border: OutlineInputBorder()),
                      onChanged: (_) => setState(() { _partner = null; _lookupMsg = null; }),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      key: const Key('partner-find'),
                      onPressed: _mobile.hasMatch(_phone.text) && !_looking ? _find : null,
                      child: Text(_looking ? '…' : 'Find'),
                    ),
                  ),
                ]),
                if (_partner != null)
                  ListTile(
                    key: const Key('partner-found'),
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.check_circle, color: Colors.green),
                    title: Text(_partner!.fullName),
                    subtitle: const Text('Will be entered with you'),
                  ),
                if (_lookupMsg != null)
                  Padding(padding: const EdgeInsets.only(top: 8), child: Text(_lookupMsg!, style: theme.textTheme.bodySmall)),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, key: const Key('register-error'), style: TextStyle(color: theme.colorScheme.error)),
              ],
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('register-submit'),
                onPressed: ready && !_submitting ? _submit : null,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(_submitting ? 'Registering…' : cta),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ]),
      );
}
