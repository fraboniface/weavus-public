// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

User _$UserFromJson(Map<String, dynamic> json) => User(
      id: (json['id'] as num).toInt(),
      username: json['username'] as String,
      firstname: json['firstname'] as String,
      lastname: json['lastname'] as String,
      createdAt: DateTimeExtension.parseUtc(json['created_at'] as String),
      profilePicture: json['profile_picture'] as String?,
      preferredCurrency: json['preferred_currency'] as String? ?? 'EUR',
    );

Map<String, dynamic> _$UserToJson(User instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'username': instance.username,
    'firstname': instance.firstname,
    'lastname': instance.lastname,
    'created_at': instance.createdAt.toIso8601String(),
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('profile_picture', instance.profilePicture);
  val['preferred_currency'] = instance.preferredCurrency;
  return val;
}

Contact _$ContactFromJson(Map<String, dynamic> json) => Contact(
      id: (json['id'] as num).toInt(),
      createdAt: DateTimeExtension.parseUtc(json['created_at'] as String),
      firstname: json['firstname'] as String,
      lastname: json['lastname'] as String,
      username: json['username'] as String,
      profilePicture: json['profile_picture'] as String?,
      isDeviceContact: json['is_device_contact'] as bool,
    );

Map<String, dynamic> _$ContactToJson(Contact instance) {
  final val = <String, dynamic>{
    'id': instance.id,
    'username': instance.username,
    'firstname': instance.firstname,
    'lastname': instance.lastname,
    'created_at': instance.createdAt.toIso8601String(),
  };

  void writeNotNull(String key, dynamic value) {
    if (value != null) {
      val[key] = value;
    }
  }

  writeNotNull('profile_picture', instance.profilePicture);
  val['is_device_contact'] = instance.isDeviceContact;
  return val;
}
