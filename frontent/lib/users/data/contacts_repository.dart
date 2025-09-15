import 'dart:convert';

import 'package:flutter_contacts/flutter_contacts.dart' show FlutterContacts;
import 'package:http/http.dart' as http;

import 'package:app/backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'user_models.dart';

// TODO: change display name to match that in contact book
// TODO: handle case where contact has multiple accounts associated with different numbers
class ContactsRepository {
  static const _noticeShownPrefsName = 'contactsNoticeShown';

  static Future<bool> get noticeShown async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_noticeShownPrefsName) ?? false;
  }

  static void setNoticeShown() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setBool(_noticeShownPrefsName, true);
  }

  /// Returns registered users present in the device's contacts.
  /// Combines [_getDeviceContactsPhones] and [_searchUsers] to do so.
  static Future<Map<int, Contact>> getContactsFromDevice() async {
    Set<String> deviceContactsPhones = await _getDeviceContactsPhones();
    Set<User> usersInDevice = await _searchUsers(deviceContactsPhones);
    return <int, Contact>{
      for (var u in usersInDevice)
        u.id: Contact.fromUser(u, isDeviceContact: true)
    };
  }

  /// Fetches phone numbers from the device contacts.
  /// Requests the user's permission if called for the first time.
  static Future<Set<String>> _getDeviceContactsPhones() async {
    if (await FlutterContacts.requestPermission()) {
      final phoneContacts =
          await FlutterContacts.getContacts(withProperties: true);
      final phones = phoneContacts.expand((c) => c.phones).map((p) {
        if (p.normalizedNumber.isNotEmpty) {
          return p.normalizedNumber;
        } else {
          // removes whitespaces and groupes like (0) in +33 (0) 6 XX XX XX XX
          var s = p.number.replaceAll(RegExp(r'\(\d+\)|\s+'), '');
          // TODO: hacky solution that works for France, find a more general one
          if (s.startsWith('06') || s.startsWith('07')) {
            s = "+33${s.substring(1)}";
          }
          return s;
        }
      }).toSet();
      return phones;
    } else {
      return const {};
    }
  }

  /// Sends a list [phoneNumbers] to the backend and returns a Set
  /// of corresponding registered users.
  /// Phone numbers without a registered users have no corresponding output.
  static Future<Set<User>> _searchUsers(Iterable<String> phoneNumbers) async {
    final formattedUsernames = List<Map<String, String>>.from([
      for (var number in phoneNumbers) {'username': number}
    ]);
    final request = http.Request("POST", uri.resolve('search-users'));
    request.headers['Content-Type'] = "application/json";
    request.body = jsonEncode(formattedUsernames);
    final result = await requestWrapper(request);
    return result.when((response) {
      final data = safeDecode(response.bodyBytes);
      return Set<User>.from(data.map((userData) => User.fromJson(userData)));
    }, (error) => const {});
  }
}
