import 'package:supabase_flutter/supabase_flutter.dart';

/// An error whose message is already fit to show to a player.
class AppException implements Exception {
  const AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Turns backend errors (raised as "CODE: detail") into plain messages.
String friendlyError(Object error) {
  if (error is AppException) return error.message;
  if (error is AuthException) {
    final m = error.message.toLowerCase();
    if (m.contains('expired') || m.contains('invalid')) {
      return 'That code is wrong or has expired. Request a new one.';
    }
    if (m.contains('rate') || m.contains('seconds')) return 'Please wait a few seconds before trying again.';
    return 'Sign-in failed. Please try again.';
  }
  String raw;
  if (error is PostgrestException) {
    if (error.code == '23514') return 'Check the dates: the end date and registration deadline must not be before the start.';
    raw = error.message;
  } else if (error is FunctionException) {
    final d = error.details;
    raw = d is Map && d['error'] is String ? d['error'] as String : 'FUNCTION_${error.status}';
  } else {
    raw = error.toString();
  }
  final i = raw.indexOf(':');
  final code = (i < 0 ? raw : raw.substring(0, i)).trim();
  final detail = i < 0 ? '' : raw.substring(i + 1).trim();
  return switch (code) {
    'AUTH_REQUIRED' => 'Please sign in first.',
    'REGISTRATION_CLOSED' => 'Registration is closed for this event.',
    'ALREADY_REGISTERED' => 'You or your partner are already entered in this event.',
    'PARTNER_REQUIRED' => 'Doubles events need a partner.',
    'INELIGIBLE' => 'Not eligible: $detail.',
    'PROFILE_INCOMPLETE' => 'Complete your profile first: $detail.',
    'INVALID_ENTRY' => detail.isEmpty ? 'This entry is not valid.' : '${_cap(detail)}.',
    'NOT_PAYABLE' => 'This entry no longer needs a payment.',
    'PAYMENT_WINDOW_EXPIRED' => 'Your 30-minute hold has expired. Register again if spots are left.',
    'INVALID_PHONE' => 'Enter a 10-digit mobile number.',
    'FORBIDDEN' => "You don't have permission to do that.",
    'NOT_FOUND' => 'This item no longer exists.',
    'DRAW_PUBLISHED' => 'The draw is out. Contact the organizer to withdraw.',
    'PAYMENT_PROVIDER_ERROR' => 'The payment service is unavailable. Try again in a minute.',
    'KYC_REQUIRED' => 'Paid events need verified payout details before registration opens.',
    'VENUE_REQUIRED' => 'Add a venue before opening registration.',
    'EVENTS_REQUIRED' => 'Add at least one event before opening registration.',
    'INVALID_DATES' => 'The start date is in the past. Change the dates first.',
    'INVALID_STATE' => detail.isEmpty ? 'That is not possible at this stage.' : 'Not possible right now: ${detail.replaceAll('_', ' ')}.',
    'NOT_ENOUGH_ENTRIES' => 'A draw needs at least 2 confirmed entries.',
    'DRAW_LOCKED' => 'Matches have been played, so the draw can no longer be changed.',
    'PLAYER_NOT_FOUND' => 'No account with that number yet. Ask them to sign in to TournamentSphere once, then try again.',
    'EVENT_LOCKED' => 'Fee, format and category cannot change once players have entered.',
    _ => 'Something went wrong. Please try again.',
  };
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
