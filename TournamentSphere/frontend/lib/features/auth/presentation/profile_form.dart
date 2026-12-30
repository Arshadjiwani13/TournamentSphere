import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/errors.dart';
import '../cubit/auth_cubit.dart';
import '../domain/profile.dart';

/// Name, gender and date of birth: used for event eligibility (category, age).
class ProfileForm extends StatefulWidget {
  const ProfileForm({super.key, this.initial, this.submitLabel = 'Save and continue'});
  final Profile? initial;
  final String submitLabel;

  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  late final _name = TextEditingController(text: widget.initial?.fullName ?? '');
  late Gender? _gender = widget.initial?.gender;
  late DateTime? _dob = widget.initial?.dateOfBirth;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  bool get _valid => _name.text.trim().length >= 2 && _gender != null && _dob != null;

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 25),
      firstDate: DateTime(1930),
      lastDate: DateTime(now.year - 4, now.month, now.day),
      helpText: 'Date of birth',
    );
    if (picked != null) setState(() => _dob = picked);
  }

  Future<void> _save() async {
    setState(() { _saving = true; _error = null; });
    try {
      await context.read<AuthCubit>().saveProfile(fullName: _name.text, gender: _gender!, dateOfBirth: _dob!);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('profile-name'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Full name', border: OutlineInputBorder()),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 20),
        Text('Gender', style: theme.textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<Gender>(
          key: const Key('profile-gender'),
          emptySelectionAllowed: true,
          segments: const [
            ButtonSegment(value: Gender.male, label: Text('Male')),
            ButtonSegment(value: Gender.female, label: Text('Female')),
            ButtonSegment(value: Gender.other, label: Text('Other')),
          ],
          selected: {if (_gender != null) _gender!},
          onSelectionChanged: (s) => setState(() => _gender = s.isEmpty ? null : s.first),
        ),
        const SizedBox(height: 6),
        Text("Used for men's, women's and mixed events.", style: theme.textTheme.bodySmall),
        const SizedBox(height: 20),
        OutlinedButton.icon(
          key: const Key('profile-dob'),
          onPressed: _pickDob,
          icon: const Icon(Icons.cake_outlined),
          label: Text(_dob == null ? 'Date of birth' : DateFormat('d MMM y').format(_dob!)),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), alignment: Alignment.centerLeft),
        ),
        const SizedBox(height: 6),
        Text('Used for age-group events such as U-19.', style: theme.textTheme.bodySmall),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 24),
        FilledButton(
          key: const Key('profile-save'),
          onPressed: _valid && !_saving ? _save : null,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
          child: Text(_saving ? 'Saving…' : widget.submitLabel),
        ),
      ],
    );
  }
}
