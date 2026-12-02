import 'package:supabase_flutter/supabase_flutter.dart';

enum AccountFailureKind {
  notConfigured,
  notAuthenticated,
  invalid,
  rateLimited,
  closed,
  notFound,
  network,
  unknown,
}

class AccountFailure implements Exception {
  const AccountFailure(this.kind, {this.code, this.message});

  final AccountFailureKind kind;
  final String? code;
  final String? message;

  factory AccountFailure.from(Object error) {
    if (error is AccountFailure) return error;
    if (error is PostgrestException) return _fromPostgrest(error);
    if (error is AuthException) {
      return AccountFailure(
        AccountFailureKind.notAuthenticated,
        code: error.code,
        message: error.message,
      );
    }
    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('clientexception') ||
        text.contains('failed host lookup') ||
        text.contains('networkexception')) {
      return AccountFailure(AccountFailureKind.network, message: text);
    }
    return AccountFailure(
      AccountFailureKind.unknown,
      message: error.toString(),
    );
  }

  static AccountFailure _fromPostgrest(PostgrestException error) {
    final blob = '${error.code} ${error.message} ${error.details} ${error.hint}'
        .toLowerCase();
    return AccountFailure(
      _kindFor(blob),
      code: error.code,
      message: error.message,
    );
  }

  static AccountFailureKind _kindFor(String blob) {
    if (blob.contains('jwt') ||
        blob.contains('not_authenticated') ||
        blob.contains('permission denied')) {
      return AccountFailureKind.notAuthenticated;
    }
    if (blob.contains('too_many_open_tickets') ||
        blob.contains('rate_limit_exceeded')) {
      return AccountFailureKind.rateLimited;
    }
    if (blob.contains('ticket_closed')) return AccountFailureKind.closed;
    if (blob.contains('ticket_not_found') ||
        blob.contains('invalid input syntax') ||
        blob.contains('pgrst116')) {
      return AccountFailureKind.notFound;
    }
    if (blob.contains('23514') || blob.contains('check constraint')) {
      return AccountFailureKind.invalid;
    }
    if (blob.contains('socketexception') || blob.contains('failed host')) {
      return AccountFailureKind.network;
    }
    return AccountFailureKind.unknown;
  }

  @override
  String toString() => 'AccountFailure($kind, code: $code)';
}
