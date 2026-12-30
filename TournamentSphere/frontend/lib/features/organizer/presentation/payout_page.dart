import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/errors.dart';
import '../data/organizer_repository.dart';
import '../domain/organizer_models.dart';

/// Where entry fees are paid out. Only masked details are stored; full KYC is
/// done with the payment partner.
class PayoutPage extends StatefulWidget {
  const PayoutPage({super.key});

  static Future<void> open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PayoutPage()));

  @override
  State<PayoutPage> createState() => _PayoutPageState();
}

class _PayoutPageState extends State<PayoutPage> {
  final _name = TextEditingController();
  final _upi = TextEditingController();
  final _bank4 = TextEditingController();
  final _ifsc = TextEditingController();
  final _pan4 = TextEditingController();
  final _gstin = TextEditingController();
  PayoutAccount? _existing;
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    context.read<OrganizerRepository>().payoutAccount().then((a) {
      if (!mounted) return;
      setState(() {
        _existing = a;
        _loading = false;
        if (a != null) {
          _name.text = a.legalName;
          _upi.text = a.upiVpa ?? '';
          _bank4.text = a.bankLast4 ?? '';
          _ifsc.text = a.ifsc ?? '';
          _pan4.text = a.panLast4 ?? '';
          _gstin.text = a.gstin ?? '';
        }
      });
    }, onError: (Object e) {
      if (mounted) setState(() { _loading = false; _error = friendlyError(e); });
    });
  }

  @override
  void dispose() {
    for (final c in [_name, _upi, _bank4, _ifsc, _pan4, _gstin]) {
      c.dispose();
    }
    super.dispose();
  }

  PayoutDraft get _draft => PayoutDraft(
        legalName: _name.text, upiVpa: _upi.text.trim(), bankLast4: _bank4.text.trim(), ifsc: _ifsc.text.trim().toUpperCase(),
        panLast4: _pan4.text.trim().toUpperCase(), gstin: _gstin.text.trim().toUpperCase());

  Future<void> _save() async {
    final problem = _draft.problem;
    if (problem != null) return setState(() => _error = problem);
    setState(() { _saving = true; _error = null; });
    try {
      final repo = context.read<OrganizerRepository>();
      await repo.savePayout(_draft);
      final a = await repo.payoutAccount();
      if (!mounted) return;
      setState(() => _existing = a);
      ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(const SnackBar(content: Text('Payout details saved. Status: under review.')));
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _field(TextEditingController c, String label, {String? hint, Key? key, int? max, TextCapitalization caps = TextCapitalization.none}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextField(
          key: key,
          controller: c,
          textCapitalization: caps,
          inputFormatters: [if (max != null) LengthLimitingTextInputFormatter(max)],
          decoration: InputDecoration(labelText: label, hintText: hint, border: const OutlineInputBorder()),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _existing?.kycStatus;
    final (statusText, statusColor) = switch (status) {
      'verified' => ('Verified: paid registration can open', Colors.green.shade700),
      'rejected' => ('Not accepted${_existing?.notes != null ? ': ${_existing!.notes}' : ''}. Update and save again.', theme.colorScheme.error),
      'pending' => ('Under review. You can prepare tournaments meanwhile; paid registration opens once verified.', theme.colorScheme.tertiary),
      _ => ('Not set up yet', theme.colorScheme.outline),
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Payout details')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(20), children: [
              Card(
                child: ListTile(
                  key: const Key('kyc-status'),
                  leading: Icon(status == 'verified' ? Icons.verified : Icons.hourglass_top, color: statusColor),
                  title: Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 12),
              Text('Entry fees are collected by our payment partner and paid out to this account. '
                  'We keep only masked details here; full KYC is completed with the payment partner.',
                  style: theme.textTheme.bodyMedium),
              const SizedBox(height: 20),
              _field(_name, 'Legal name (person, club or company)', key: const Key('payout-name'), caps: TextCapitalization.words),
              Text('Receive by UPI', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              _field(_upi, 'UPI ID', hint: 'clubname@okbank', key: const Key('payout-upi')),
              Text('or by bank transfer', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _field(_bank4, 'Account no. last 4', max: 4)),
                const SizedBox(width: 12),
                Expanded(child: _field(_ifsc, 'IFSC', hint: 'HDFC0001234', max: 11, caps: TextCapitalization.characters)),
              ]),
              Text('Tax details (optional)', style: theme.textTheme.titleSmall),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(child: _field(_pan4, 'PAN last 4', hint: '432K', max: 4, caps: TextCapitalization.characters)),
                const SizedBox(width: 12),
                Expanded(child: _field(_gstin, 'GSTIN', max: 15, caps: TextCapitalization.characters)),
              ]),
              if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(_error!, style: TextStyle(color: theme.colorScheme.error))),
              FilledButton(
                key: const Key('payout-save'),
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                child: Text(_saving ? 'Saving…' : 'Save for review'),
              ),
            ]),
    );
  }
}
