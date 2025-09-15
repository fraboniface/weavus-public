part of 'users_bloc.dart';

enum UserStatus {
  initial,
  loading,
  editSuccessful,
  editFailed,
  pictureChangeSuccessful,
  pictureChangeFailed,
  accountDeleted,
  accountDeleteFailed
}

final specialUser = User(
    id: 0,
    createdAt: DateTime(1995, 3, 11),
    firstname: 'Weavus',
    lastname: '',
    username: 'weavus');

class UsersState extends Equatable {
  const UsersState(
      {this.currentUser,
      this.contacts = const {},
      this.status = UserStatus.initial,
      this.themeMode = ThemeMode.system});

  UsersState copyWith(
          {User? currentUser,
          Map<int, Contact>? contacts,
          UserStatus? status,
          ThemeMode? themeMode}) =>
      UsersState(
          currentUser: currentUser ?? this.currentUser,
          contacts: contacts ?? this.contacts,
          status: status ?? this.status,
          themeMode: themeMode ?? this.themeMode);

  /// Current user. Null if not set yet (or set to null at logout).
  final User? currentUser;

  /// Map <userId, user> of contacts, where contacts are other users
  /// that are present in the device's contacts, or with whom the current
  /// user has at least one event in common.
  final Map<int, Contact> contacts;

  /// Status of the last operation made on the user. Used to display errors.
  final UserStatus status;

  /// Preferred theme mode (dark, light, system)
  final ThemeMode themeMode;

  Map<int, User> get contactsWithCurrent =>
      currentUser == null ? contacts : Map.of(contacts)
        ..[currentUser!.id] = currentUser!;

  User? getUserWithId(int userId) => userId == 0
      ? specialUser
      : userId == currentUser?.id
          ? currentUser
          : contacts[userId];

  Set<User> getUsersFromIds(Iterable<int> ids, {keepCurrent = true}) {
    final res = <User>{};
    if (ids.contains(currentUser?.id)) {
      res.add(Contact.fromUser(currentUser!, isDeviceContact: true));
    }
    contacts.forEach((key, value) {
      if (ids.contains(key) && key != currentUser?.id) {
        res.add(value);
      }
    });
    if (!keepCurrent) {
      res.removeWhere((c) => c.id == currentUser?.id);
    }
    return res;
  }

  /// Search contacts with either first name or last name starting with query.
  /// Insensitive to case and diacritics (accents).
  /// TODO: the use of includeOnly could be a lot more efficient by iterating over it instead of all contacts.
  List<User> searchContacts(String query,
      {Set<int>? toExclude, Set<int>? includeOnly}) {
    query = removeDiacritics(query.toLowerCase());
    var results = <User>[];
    for (Contact c in contacts.values) {
      if (includeOnly != null && !includeOnly.contains(c.id)) continue;
      if (removeDiacritics(c.firstname.toLowerCase()).startsWith(query) ||
          removeDiacritics(c.lastname.toLowerCase()).startsWith(query)) {
        results.add(c);
      }
    }
    if (toExclude != null) {
      results.removeWhere((u) => toExclude.contains(u.id));
    }
    results.remove(currentUser);
    return results;
  }

  @override
  List<Object?> get props => [currentUser, contacts, status, themeMode];
}

final class UsersBlocInitial extends UsersState {}
