part of 'users_bloc.dart';

sealed class UsersBlocEvent extends Equatable {
  const UsersBlocEvent();

  @override
  List<Object> get props => [];
}

/// Starts the listener that will keep currentUser in sync with auth
final class UsersListenToAuth extends UsersBlocEvent {}

/// Starts the listener that sets the current user and update contacts on each global pull.
final class UsersListenToGlobalSync extends UsersBlocEvent {}

/// Starts the listener that update contacts at each event update
final class UsersListenToEventSync extends UsersBlocEvent {}

/// Event triggered when the app needs to access device contacts.
/// The first time this is called, this will request the user's permission.
final class ContactsFromDeviceRequested extends UsersBlocEvent {}

/// Sets the boolean tellng whether the has seen the information dialog on contacts already
final class ContactsNoticeShown extends UsersBlocEvent {}

/// Pushes changes to the user information to the backend.
final class EditUser extends UsersBlocEvent {
  const EditUser(
      {required this.username,
      required this.firstname,
      required this.lastname});
  final String username;
  final String firstname;
  final String lastname;

  @override
  List<Object> get props => [username, firstname, lastname];
}

/// Uploads new profile pic to cloud storage and saves the
/// returned URL as the new profile pic in the DB.
/// Also deletes the old profile pic from the cloud storage.
final class ChangeProfilePicture extends UsersBlocEvent {
  final XFile imageFile;
  final Future<Result<String, Exception>> Function(
      {required String objectName,
      XFile? file,
      Uint8List? bytes,
      MediaType? mediaType})? uploadFunc;
  const ChangeProfilePicture(this.imageFile, {this.uploadFunc});

  @override
  List<Object> get props => [imageFile];
}

/// Deletes the profile pic from the cloud storage and
/// sets the profile pic field to null in the backend DB.
final class ProfilePictureDeleted extends UsersBlocEvent {}

/// Changes the user's preferred currency
/// i.e. the default currency used for events
final class SetPreferredCurrency extends UsersBlocEvent {
  final String currency;
  const SetPreferredCurrency(this.currency);
}

/// Sets the preferred theme mode of the user.
final class SetThemeMode extends UsersBlocEvent {
  final ThemeMode themeMode;
  const SetThemeMode(this.themeMode);
}

final class AccountDeleteRequested extends UsersBlocEvent {
  final bool deleteAllData;
  const AccountDeleteRequested({required this.deleteAllData});
}
