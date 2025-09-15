import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

class ContactsList extends StatefulWidget {
  const ContactsList({super.key});

  @override
  State<ContactsList> createState() => _ContactsListState();
}

class _ContactsListState extends State<ContactsList> {
  @override
  void initState() {
    super.initState();
    final bloc = context.read<UsersBloc>();
    bloc.contactsNoticeShown.then((shown) {
      if (shown) {
        bloc.add(ContactsFromDeviceRequested());
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (mounted) {
            await showDialog(
                barrierDismissible: false,
                context: context,
                builder: (context) => const DeviceContactsDialog());
            bloc.add(ContactsFromDeviceRequested());
          }
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    return Scaffold(
        appBar: AppBar(title: Text(localization.contacts)),
        body: BlocBuilder<UsersBloc, UsersState>(builder: (context, state) {
          final List<User> orderedContacts = state.contacts.values.toList()
            ..sort((user1, user2) =>
                user1.fullname.diacriticCompareTo(user2.fullname));
          orderedContacts.remove(state.currentUser);
          return orderedContacts.isEmpty
              ? Center(
                  child: Padding(
                      padding: const EdgeInsets.all(30),
                      child: Text(
                          AppLocalizations.of(context)!.contactsPlaceholder,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyLarge)))
              : ListView.builder(
                  itemCount: orderedContacts.length,
                  itemBuilder: (context, index) {
                    final contact = orderedContacts[index];
                    return ContactDetails(
                        userId: contact.id,
                        child: ListTile(
                            leading: UserAvatar(contact.id),
                            title: Text(contact.fullname)));
                  });
        }));
  }
}

class ContactDetails extends StatelessWidget {
  const ContactDetails(
      {super.key, required this.child, required this.userId, this.eventId});
  final Widget child;
  final int userId;
  final int? eventId;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
        onTap: () => showDialog(
            context: context,
            builder: (context) =>
                Dialog(child: ContactCard(userId, eventId: eventId))),
        child: child);
  }
}

class ContactCard extends StatelessWidget {
  const ContactCard(this.contactId, {super.key, this.eventId});
  final int contactId;
  final int? eventId;

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    const defaultPic = Icon(Icons.person, size: 200);
    final defaultName = localization.unknown;
    return Builder(builder: (context) {
      final user = context.read<UsersBloc>().state.getUserWithId(contactId);
      final elements = <Widget>[
        Flexible(
            child: ClipRRect(
                borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20)),
                child: contactId == 0
                    ? Image.asset('assets/icon.png')
                    : user?.profilePicture != null
                        ? CachedNetworkImage(
                            imageUrl: user!.profilePicture!,
                          )
                        : defaultPic)),
        Padding(
            padding: const EdgeInsets.all(20),
            child: Text(user?.fullname ?? defaultName,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge))
      ];

      if (eventId != null) {
        final currentUserEvent =
            context.read<UsersEventsBloc>().state.get(eventId);
        final contactUserEvent = context.select<UsersEventsBloc, UserEvent?>(
            (bloc) => bloc.state.get(eventId, contactId: contactId));
        final isGroup = context.select<EventsBloc, bool>(
            (bloc) => bloc.state.events[eventId]?.isGroup ?? false);
        if (contactUserEvent != null &&
            currentUserEvent?.isOrganizer == true &&
            currentUserEvent?.userId != contactId) {
          if (!isGroup) {
            elements.add(ParticipationMenuButton(
                eventId: eventId!, contactId: contactId));
          }
          elements.add(TextButton(
              onPressed: () {
                context.read<UsersEventsBloc>().add(SetAdmin(
                    eventId: contactUserEvent.eventId,
                    userId: contactUserEvent.userId,
                    admin: !contactUserEvent.isOrganizer));
                Navigator.of(context).pop();
              },
              child: contactUserEvent.isOrganizer
                  ? isGroup
                      ? Text(localization.unmakeAdmin)
                      : Text(localization.unmakeOrganizer)
                  : isGroup
                      ? Text(localization.makeAdmin)
                      : Text(localization.makeOrganizer)));
        }
      }
      return Column(mainAxisSize: MainAxisSize.min, children: elements);
    });
  }
}

class DeviceContactsDialog extends StatelessWidget {
  const DeviceContactsDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(localization.contactsDialogTitle),
      content: SingleChildScrollView(
        child: Text(localization.contactsDialogContent),
      ),
      actions: [
        TextButton(
            onPressed: () {
              context.read<UsersBloc>().add(ContactsNoticeShown());
              Navigator.pop(context, true);
            },
            child: Text(localization.contactsDialogConfirm)),
      ],
    );
  }
}
