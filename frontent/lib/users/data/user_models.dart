import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:app/extensions.dart';

part 'user_models.g.dart';

/// Represents the basic information of a user.
/// For now, this includes both the current user and his or her contacts.
@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class User extends Equatable {
  const User(
      {required this.id,
      required this.username,
      required this.firstname,
      required this.lastname,
      required this.createdAt,
      this.profilePicture,
      this.preferredCurrency = 'EUR'});

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  final int id;

  /// The user's phone number with the country code.
  /// For example +331234578.
  final String username;
  final String firstname;
  final String lastname;
  @JsonKey(fromJson: DateTimeExtension.parseUtc)
  final DateTime createdAt;

  /// URL where the profile picture is stored
  final String? profilePicture;

  /// Default currency used for events
  final String preferredCurrency;

  String get fullname => "$firstname $lastname";

  User copyWithInfo(
          {String? username,
          String? firstname,
          String? lastname,
          String? preferredCurrency}) =>
      User(
          id: id,
          createdAt: createdAt,
          username: username ?? this.username,
          firstname: firstname ?? this.firstname,
          lastname: lastname ?? this.lastname,
          profilePicture: profilePicture,
          preferredCurrency: preferredCurrency ?? this.preferredCurrency);

  User copyWithProfilePic(String? imageUrl) => User(
      id: id,
      createdAt: createdAt,
      username: username,
      firstname: firstname,
      lastname: lastname,
      profilePicture: imageUrl,
      preferredCurrency: preferredCurrency);

  @override
  List<Object?> get props =>
      [id, username, firstname, lastname, profilePicture, preferredCurrency];
}

@JsonSerializable(fieldRename: FieldRename.snake, includeIfNull: false)
class Contact extends User {
  const Contact(
      {required super.id,
      required super.createdAt,
      required super.firstname,
      required super.lastname,
      required super.username,
      super.profilePicture,
      required this.isDeviceContact});

  factory Contact.fromUser(User user, {required bool isDeviceContact}) =>
      Contact(
          id: user.id,
          createdAt: user.createdAt,
          username: user.username,
          firstname: user.firstname,
          lastname: user.lastname,
          profilePicture: user.profilePicture,
          isDeviceContact: isDeviceContact);

  /// Whether the phone number of this contact is in the current user's device contacts.
  final bool isDeviceContact;

  @override
  List<Object?> get props => super.props + [isDeviceContact];

  factory Contact.fromJson(Map<String, dynamic> json) =>
      _$ContactFromJson(json);

  @override
  Map<String, dynamic> toJson() => _$ContactToJson(this);
}
