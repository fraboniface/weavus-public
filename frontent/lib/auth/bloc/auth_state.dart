part of 'auth_bloc.dart';

enum AuthStep {
  initial,
  phone,
  phoneInvalid,
  otp,
  otpInvalid,
  signup,
  signupError,
  authenticatedFirstTime,
  authenticated
}

class AuthState extends Equatable {
  const AuthState(
      {this.phoneNumber,
      this.errorCounter = 0,
      this.authenticated,
      this.online,
      this.step = AuthStep.initial});

  AuthState copyWith(
          {PhoneNumber? phoneNumber,
          int? errorCounter,
          Wrapped<bool?>? authenticated,
          Wrapped<bool?>? online = const Wrapped.value(true),
          AuthStep? step}) =>
      AuthState(
          phoneNumber: phoneNumber ?? this.phoneNumber,
          errorCounter: errorCounter ?? this.errorCounter,
          authenticated:
              authenticated != null ? authenticated.value : this.authenticated,
          online: online != null ? online.value : this.online,
          step: step ?? this.step);

  AuthState loading() => copyWith(online: const Wrapped.value(null));

  AuthState offline() => copyWith(
      online: const Wrapped.value(false), errorCounter: errorCounter + 1);

  AuthState authenticate({bool first = false}) => copyWith(
      authenticated: const Wrapped.value(true),
      step: first ? AuthStep.authenticatedFirstTime : AuthStep.authenticated);

  /// Phone number of the user once it has been entered
  final PhoneNumber? phoneNumber;

  /// Counter to change the state without changing the phoneNumber.
  ///
  /// Without this, the same error repeated multiple times would yield the
  /// same state every time, so [BlocListener] objects wouldn't be triggered
  /// after the first time.
  final int errorCounter;

  /// Wether the user is authenticated. null corresponds to the initial
  /// uncertain state.
  final bool? authenticated;

  /// Whether the last request from this bloc received a response from the server.
  /// null means the app is awaiting a response, i.e. a loading state.
  final bool? online;

  /// Step of the auth flow at which the user is.
  final AuthStep step;

  String? get formattedNumber => phoneNumber?.phoneNumber?.replaceAll(' ', '');

  @override
  List<Object?> get props =>
      [phoneNumber, errorCounter, authenticated, online, step];
}

final class AuthInitial extends AuthState {}
