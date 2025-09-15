part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object> get props => [];
}

/// Triggers a global pull of the user's data that will overwrite all local data
final class GlobalSyncRequested extends AuthEvent {}

/// Logs the user out locally.
///
/// Locally, this deletes the secure storage and BLoCs data.
/// In the backend, it deletes the refresh and app registration tokens.
final class LogoutRequested extends AuthEvent {}

final class LogoutAfterAccountDeleted extends AuthEvent {}

/// Logs the user in in offline mode.
///
/// Used when a non-null user has been restored from local data.
/// This should yield a temporary state where the user will be authentified
/// or logged out when internet access comes back.
final class AuthenticatedFromLocalData extends AuthEvent {}

/// Triggers the sending of an SMS OTP to [number] and navigation to [OTPScreen].
final class PhoneNumberEntered extends AuthEvent {
  final PhoneNumber number;
  const PhoneNumberEntered(this.number);

  @override
  List<Object> get props => [number];
}

/// Triggers verification of the SMS OTP [otp] entered by the user.
///
/// If valid, the user is:
/// - logged in if an account with the same phone number exists;
/// - invited to registered otherwise.
final class OTPEntered extends AuthEvent {
  final String otp;
  const OTPEntered({required this.otp});

  @override
  List<Object> get props => [otp];
}

/// Registers the user with the given [firstname] and [lastname].
final class RegisterPressed extends AuthEvent {
  final String firstname;
  final String lastname;
  final String language;
  const RegisterPressed(
      {required this.firstname,
      required this.lastname,
      required this.language});

  @override
  List<Object> get props => [firstname, lastname, language];
}

final class AuthStepSet extends AuthEvent {
  final AuthStep step;
  const AuthStepSet(this.step);
}
