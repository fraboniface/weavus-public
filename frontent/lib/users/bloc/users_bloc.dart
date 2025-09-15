import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:diacritic/diacritic.dart';
import 'package:equatable/equatable.dart';
import 'package:http_parser/http_parser.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ulid/ulid.dart';

import 'package:app/auth/auth.dart';
import 'package:app/backend.dart';
import 'package:app/cloud_storage.dart';
import 'package:app/events/events.dart';
import 'package:app/general/global_sync_repository.dart';
import 'package:app/users/users.dart';

part 'users_bloc_event.dart';
part 'users_state.dart';

class UsersBloc extends HydratedBloc<UsersBlocEvent, UsersState> {
  UsersBloc(
      {required UserRepository userRepository,
      required AuthRepository authRepository,
      required EventsRepository eventsRepository,
      required GlobalSyncRepository globalSyncRepository})
      : _authRepository = authRepository,
        _eventsRepository = eventsRepository,
        _globalSyncRepository = globalSyncRepository,
        _userRepository = userRepository,
        super(UsersBlocInitial()) {
    on<UsersListenToAuth>((_, emit) async {
      await emit.forEach(_authRepository.userStream,
          onData: (user) => state.copyWith(currentUser: user));
    });

    on<UsersListenToGlobalSync>((event, emit) async {
      await emit.forEach(_globalSyncRepository.userStream, onData: (record) {
        if (record == null) {
          // null is a delete signal on logout
          return UsersBlocInitial();
        } else {
          return state.copyWith(
              currentUser: record.user,
              contacts: _getUpdatedContactsFromEvents(record.usersFromEvents,
                  removeOld: true));
        }
      });
    });

    on<UsersListenToEventSync>((_, emit) async {
      await emit.forEach(_eventsRepository.eventsStream, onData: (record) {
        if (record.event != null) {
          final newContacts =
              _getUpdatedContactsFromEvents(record.event!.users.toSet());
          return state.copyWith(contacts: newContacts);
        }
        return state;
      });
    });

    on<EditUser>((event, emit) async {
      emit(state.copyWith(status: UserStatus.loading));
      final result = await _userRepository.editUser(
          username: event.username,
          firstname: event.firstname,
          lastname: event.lastname);
      await result.when((User newUser) async {
        emit(state.copyWith(
            currentUser: state.currentUser?.copyWithInfo(
                username: newUser.username,
                firstname: newUser.firstname,
                lastname: newUser.lastname),
            status: UserStatus.editSuccessful));
      }, (error) {
        addError(error);
        emit(state.copyWith(status: UserStatus.editFailed));
      });
    });

    on<ChangeProfilePicture>((event, emit) async {
      emit(state.copyWith(status: UserStatus.loading));
      final objectName = 'profile-pics/${Ulid()}.jpg';
      final uploadFunc = event.uploadFunc ?? uploadFile;
      final uploadResult =
          await uploadFunc(file: event.imageFile, objectName: objectName);
      await uploadResult.when((String imageUrl) async {
        final result =
            await _userRepository.changeProfilePicture(imageUrl: imageUrl);
        await result.when((String newImageUrl) async {
          emit(state.copyWith(
              currentUser: state.currentUser?.copyWithProfilePic(newImageUrl),
              status: UserStatus.pictureChangeSuccessful));
        }, (error) async {
          addError(error);
          emit(state.copyWith(status: UserStatus.pictureChangeFailed));
        });
      }, (error) async {
        addError(error);
        emit(state.copyWith(status: UserStatus.pictureChangeFailed));
      });
    });

    on<ProfilePictureDeleted>((event, emit) async {
      final result = await _userRepository.deleteProfilePicture();
      await result.when((success) async {
        emit(state.copyWith(
            currentUser: state.currentUser?.copyWithProfilePic(null)));
      }, (error) async {
        addError(error);
        emit(state.copyWith(status: UserStatus.pictureChangeFailed));
      });
    });

    on<SetPreferredCurrency>((event, emit) async {
      final result = await _userRepository.setPreferredCurrency(event.currency);
      await result.when((success) async {
        emit(state.copyWith(
            currentUser: state.currentUser
                ?.copyWithInfo(preferredCurrency: event.currency)));
      }, (error) async {
        addError(error);
        emit(state.copyWith(status: UserStatus.editFailed));
      });
    });

    on<ContactsNoticeShown>((event, emit) async {
      ContactsRepository.setNoticeShown();
    });

    on<SetThemeMode>((event, emit) async {
      emit(state.copyWith(themeMode: event.themeMode));
    });

    on<ContactsFromDeviceRequested>((event, emit) async {
      Map<int, Contact> deviceContacts =
          await ContactsRepository.getContactsFromDevice();
      deviceContacts.remove(state.currentUser?.id);
      emit(state.copyWith(
          contacts: Map.of(state.contacts)..addAll(deviceContacts)));
    });

    on<AccountDeleteRequested>((event, emit) async {
      final result =
          await _userRepository.deleteAccount(deleteData: event.deleteAllData);
      await result.when(
          (success) async =>
              emit(state.copyWith(status: UserStatus.accountDeleted)),
          (error) async {
        addError(error);
        emit(state.copyWith(status: UserStatus.accountDeleteFailed));
      });
    });
  }

  int? get userId => state.currentUser?.id;

  Future<bool> get contactsNoticeShown => ContactsRepository.noticeShown;

  @override
  UsersState fromJson(Map<String, dynamic> json) => UsersState(
      currentUser: json['currentUser'] != null
          ? User.fromJson(json['currentUser'])
          : null,
      contacts: Map.of(json['contacts']).map(
          (key, value) => MapEntry(int.parse(key), Contact.fromJson(value))),
      themeMode: json.containsKey('themeMode')
          ? ThemeMode.values.byName(json['themeMode'])
          : ThemeMode.system);

  @override
  Map<String, dynamic> toJson(UsersState state) => {
        'currentUser': state.currentUser,
        'themeMode': state.themeMode.name,
        'contacts': state.contacts
            .map((key, value) => MapEntry(key.toString(), value.toJson())),
      };

  final AuthRepository _authRepository;
  final EventsRepository _eventsRepository;
  final GlobalSyncRepository _globalSyncRepository;
  final UserRepository _userRepository;

  Map<int, Contact> _getUpdatedContactsFromEvents(Set<User> users,
      {bool removeOld = false}) {
    final contacts = Map.of(state.contacts);
    if (removeOld) {
      contacts.removeWhere((key, value) => !value.isDeviceContact);
    }
    for (var u in users) {
      if (u.id == state.currentUser?.id) continue;
      if (contacts.containsKey(u.id)) {
        if (contacts[u.id]!.username == u.username) {
          contacts[u.id] = Contact.fromUser(u, isDeviceContact: true);
          continue;
        }
      }
      contacts[u.id] = Contact.fromUser(u, isDeviceContact: false);
    }
    contacts.remove(state.currentUser?.id);
    return contacts;
  }
}
