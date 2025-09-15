import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:intl_phone_number_input/intl_phone_number_input.dart';

import 'package:app/auth/auth.dart';
import 'package:app/backend.dart';
import 'package:app/general/general.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// BLoC managing the authentication process and authentication state of the user.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this.authRepository, required this.globalSyncRepository})
      : super(AuthInitial()) {
    on<GlobalSyncRequested>((event, emit) async {
      emit(state.loading());
      final result = await globalSyncRepository.syncAll();
      await result.when((bool fcmTokenExpired) async {
        if (state.step != AuthStep.authenticatedFirstTime) {
          emit(state.authenticate());
          if (fcmTokenExpired) {
            authRepository.updateFCMToken();
          }
        }
      }, (error) async {
        addError(error);
        switch (error) {
          case UnauthorizedException _ || NoTokenStoredException _:
            emit(state.copyWith(authenticated: const Wrapped.value(false)));
            break;
          case TimeoutException _ || SocketException _:
            emit(state.offline());
            break;
          default:
        }
      });
    });

    on<PhoneNumberEntered>((event, emit) async {
      emit(state.loading());
      final formattedNumber = event.number.phoneNumber?.replaceAll(' ', '');
      if (formattedNumber == null) {
        emit(state.copyWith(
            phoneNumber: event.number,
            step: AuthStep.phoneInvalid,
            errorCounter: state.errorCounter + 1));
        return;
      }

      final result = await authRepository.sendOTP(username: formattedNumber);
      await result.when(
          (success) async => emit(
              state.copyWith(phoneNumber: event.number, step: AuthStep.otp)),
          (error) async {
        if (error is TimeoutException || error is SocketException) {
          emit(state.offline());
        } else {
          emit(state.copyWith(
              phoneNumber: event.number,
              step: AuthStep.phoneInvalid,
              errorCounter: state.errorCounter + 1));
        }
      });
    });

    on<OTPEntered>((event, emit) async {
      emit(state.loading());
      final result = await authRepository.login(
          username: state.formattedNumber!, otp: event.otp);
      await result.when((bool userExists) async {
        if (userExists) {
          emit(state.authenticate());
        } else {
          emit(state.copyWith(step: AuthStep.signup));
        }
      }, (error) async {
        addError(error);
        if (error is TimeoutException || error is SocketException) {
          emit(state.offline());
        } else {
          emit(state.copyWith(
              step: AuthStep.otpInvalid, errorCounter: state.errorCounter + 1));
        }
      });
    });

    on<RegisterPressed>((event, emit) async {
      emit(state.loading());
      final result = await authRepository.register(
          username: state.formattedNumber!,
          firstname: event.firstname,
          lastname: event.lastname,
          language: event.language);
      await result
          .when((success) async => emit(state.authenticate(first: true)),
              (error) async {
        addError(error);
        if (error is TimeoutException || error is SocketException) {
          emit(state.offline());
        } else {
          emit(state.copyWith(
              step: AuthStep.signupError,
              errorCounter: state.errorCounter + 1));
        }
      });
    });

    on<LogoutRequested>((event, emit) async {
      authRepository.backendLogout();
      tokensManager.eraseTokens();
      globalSyncRepository.clearAll();
      emit(state.copyWith(
          authenticated: const Wrapped.value(false), step: AuthStep.phone));
    });

    on<AuthenticatedFromLocalData>((event, emit) async {
      emit(state.copyWith(
          authenticated: const Wrapped.value(true),
          online: const Wrapped.value(null)));
    });

    on<AuthStepSet>((event, emit) async {
      emit(state.copyWith(step: event.step));
    });

    on<LogoutAfterAccountDeleted>((event, emit) async {
      tokensManager.eraseTokens();
      globalSyncRepository.clearAll();
      emit(state.copyWith(
          authenticated: const Wrapped.value(false), step: AuthStep.phone));
    });
  }

  final AuthRepository authRepository;
  final GlobalSyncRepository globalSyncRepository;
}
