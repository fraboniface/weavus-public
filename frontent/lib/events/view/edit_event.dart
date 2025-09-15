import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:image_picker/image_picker.dart';

import 'package:app/events/events.dart';
import 'package:app/extensions.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class EditEvent extends StatelessWidget {
  EditEvent({super.key, this.event, bool isGroup = false})
      : isGroup = event?.isGroup ?? isGroup;
  final bool isGroup;
  final Event? event;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final int? currentUserId = context.read<UsersBloc>().userId;
    if (currentUserId == null) return const SizedBox.shrink();
    final Map<int, UserEvent> eventUsers =
        context.read<UsersEventsBloc>().state.usersEvents[event?.id] ?? {};
    return BlocProvider(
        create: (context) => EventEditCubit(
            currentUserId: currentUserId,
            isGroup: event?.isGroup ?? isGroup,
            event: event,
            eventUsers: eventUsers,
            eventsRepository: context.read<EventsRepository>(),
            mediaRepository: context.read<MediaRepository>()),
        child: Builder(
            builder: (context) => BlocListener<EventEditCubit, EventEditState>(
                listenWhen: (previous, current) =>
                    previous.status != current.status,
                listener: (context, state) {
                  switch (state.status) {
                    case EventEditStatus.eventCreated ||
                          EventEditStatus.eventCreatedWithoutCover:
                      showSuccessSnackBar(loc.eventCreated, messenger, colors);
                      openEvent(context, state.id!);
                      break;
                    case EventEditStatus.groupCreated ||
                          EventEditStatus.groupCreatedWithoutCover:
                      showSuccessSnackBar(loc.groupCreated, messenger, colors);
                      openEvent(context, state.id!);
                      break;
                    case EventEditStatus.creationFailed:
                      showErrorSnackBar(
                          loc.eventCreationFailed, messenger, colors);
                      break;
                    case EventEditStatus.updated:
                      showSuccessSnackBar(loc.eventUpdated, messenger, colors);
                      navigator.pop();
                      break;
                    case EventEditStatus.updateFailed:
                      showErrorSnackBar(
                          loc.eventUpdateFailed, messenger, colors);
                      break;
                    default:
                  }
                },
                child: Scaffold(
                    extendBodyBehindAppBar: true,
                    appBar: AppBar(
                      title: Text(event != null
                          ? ''
                          : isGroup
                              ? loc.groupsCreateTitle
                              : loc.newEvent),
                      backgroundColor: Colors.transparent,
                      actions: [
                        BlocBuilder<EventEditCubit, EventEditState>(
                          buildWhen: (previous, current) =>
                              previous.title != current.title ||
                              previous.datesInvalid != current.datesInvalid ||
                              previous.status != current.status,
                          builder: (context, state) => Padding(
                            padding: const EdgeInsets.only(right: 15),
                            child: state.status == EventEditStatus.loading
                                ? const CircularProgressIndicator()
                                : FilledButton(
                                    onPressed: state.title.isEmpty ||
                                            state.datesInvalid
                                        ? null
                                        : () {
                                            if (event == null) {
                                              context
                                                  .read<EventEditCubit>()
                                                  .create();
                                            } else {
                                              context
                                                  .read<EventEditCubit>()
                                                  .update();
                                            }
                                          },
                                    child: Text(
                                      event == null
                                          ? loc.create
                                          : loc.sendEventUpdate,
                                    ),
                                  ),
                          ),
                        )
                      ],
                    ),
                    body: SingleChildScrollView(
                        child: Column(
                      children: [
                        Stack(
                            fit: StackFit.passthrough,
                            alignment: Alignment.bottomCenter,
                            children: [
                              BlocBuilder<EventEditCubit, EventEditState>(
                                  buildWhen: (previous, current) =>
                                      previous.coverImage !=
                                          current.coverImage ||
                                      previous.coverMediaId !=
                                          current.coverMediaId,
                                  builder: (context, state) {
                                    String? url;
                                    String? path;
                                    if (state.coverMediaId != null) {
                                      final media = context
                                          .select<MediaBloc, Media?>((bloc) =>
                                              bloc.state.galleries[event?.id]
                                                  ?[state.coverMediaId]);
                                      url = (media?.light ?? media?.original)
                                          ?.url;
                                    }
                                    if (state.coverImage != null) {
                                      path = state.coverImage?.path;
                                    }
                                    return EventCoverWidget(
                                      eventId: event?.id,
                                      imageUrl: url,
                                      localPath: path,
                                      addAvatars: false,
                                    );
                                  }),
                              Column(children: [
                                BlocSelector<EventEditCubit, EventEditState,
                                        bool>(
                                    selector: (state) => state.hasCover,
                                    builder: (context, hasCover) => IconButton(
                                        onPressed: () async {
                                          final cubit =
                                              context.read<EventEditCubit>();
                                          XFile? file;
                                          if (!hasCover) {
                                            file = await pickImage();
                                          }
                                          cubit.setCoverImage(file);
                                        },
                                        icon: Icon(
                                            hasCover
                                                ? Icons.delete
                                                : Icons.add_a_photo,
                                            size: 30))),
                                const Padding(
                                    padding: EdgeInsets.only(bottom: 50)),
                                Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 50),
                                    child: TextFormField(
                                      initialValue: event?.title,
                                      maxLines: null,
                                      onTapOutside: (_) =>
                                          FocusScope.of(context).unfocus(),
                                      textAlign: TextAlign.center,
                                      style: theme.textTheme.titleLarge,
                                      onChanged: (text) => context
                                          .read<EventEditCubit>()
                                          .setTitle(text),
                                      textCapitalization:
                                          TextCapitalization.sentences,
                                      decoration: InputDecoration(
                                          hintText: isGroup
                                              ? loc.groupsCreateNameHint
                                              : loc.title),
                                    )),
                                const Padding(padding: EdgeInsets.all(20))
                              ])
                            ]),
                        if (!isGroup) const EventDatesInputWidget(),
                        if (!isGroup)
                          ListTile(
                              visualDensity: VisualDensity.compact,
                              leading: const Icon(Icons.location_on),
                              title: TextFormField(
                                initialValue: event?.location,
                                onChanged: (text) => context
                                    .read<EventEditCubit>()
                                    .setLocation(text),
                                textCapitalization: TextCapitalization.words,
                                decoration:
                                    InputDecoration(hintText: loc.location),
                              )),
                        const OrganizationWidget(),
                        Padding(
                            padding: const EdgeInsets.all(15),
                            child: TextFormField(
                              initialValue: event?.description,
                              maxLines: null,
                              minLines: 5,
                              onChanged: (text) => context
                                  .read<EventEditCubit>()
                                  .setDescription(text),
                              textCapitalization: TextCapitalization.sentences,
                              decoration: InputDecoration(
                                  border: const OutlineInputBorder(),
                                  labelText: loc.eventDescription,
                                  alignLabelWithHint: true),
                            )),
                      ],
                    ))))));
  }
}

class OrganizationWidget extends StatelessWidget {
  const OrganizationWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final cubit = context.read<EventEditCubit>();
    return Card(
      margin: const EdgeInsets.all(15),
      child: BlocBuilder<EventEditCubit, EventEditState>(
        builder: (context, state) {
          if (state.id != null) return const SizedBox.shrink();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(10),
                child: Text(
                  loc.eventSettingsOrganizationHeader,
                  textAlign: TextAlign.left,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Row(
                    children: [
                      Expanded(
                          child: RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                  loc.eventSettingsOrganizationCollectiveTitle),
                              subtitle: Text(loc
                                  .eventSettingsOrganizationCollectiveSubtitle),
                              value: false,
                              groupValue: state.centralized,
                              onChanged: (_) {
                                cubit.setCentralized(false);
                              })),
                      Expanded(
                          child: RadioListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(loc
                                  .eventSettingsOrganizationCentralizedTitle),
                              subtitle: Text(state.isGroup
                                  ? loc
                                      .eventSettingsOrganizationCentralizedSubtitleGroup
                                  : loc
                                      .eventSettingsOrganizationCentralizedSubtitle),
                              value: true,
                              groupValue: state.centralized,
                              onChanged: (_) {
                                cubit.setCentralized(true);
                              }))
                    ],
                  )),
              if (state.centralized) const EditOrganizers(),
              const EditGuests(),
              if (state.centralized)
                ListTile(
                  title: Text(state.isGroup
                      ? loc.eventSettingsPermissionsHeaderGroups
                      : loc.eventSettingsPermissionsHeader),
                  trailing: const Icon(Icons.keyboard_arrow_right),
                  onTap: () => showModalBottomSheet(
                    context: context,
                    builder: (_) => BlocBuilder<EventEditCubit, EventEditState>(
                      bloc: cubit,
                      builder: (_, state) => SwitchListTile(
                        title: Text(loc.eventSettingsGuestsCanInvite),
                        value: state.guestsCanInvite,
                        onChanged: (value) {
                          cubit.setGuestsCanInvite(!state.guestsCanInvite);
                        },
                      ),
                    ),
                  ),
                )
            ],
          );
        },
      ),
    );
  }
}

class EditOrganizers extends StatelessWidget {
  const EditOrganizers({super.key});

  @override
  Widget build(BuildContext context) {
    final localization = AppLocalizations.of(context)!;
    final currentUserId = context.read<UsersBloc>().userId!;
    return BlocBuilder<EventEditCubit, EventEditState>(
        builder: (context, state) {
      final organizersIds = state.organizersIds;
      final invitedIds = state.invitedIds.difference(organizersIds);
      final cubit = context.read<EventEditCubit>();
      return ListTile(
        leading: const Icon(Icons.local_police),
        title: Text(state.isGroup
            ? localization.groupsEditAdmins
            : localization.eventEditOrganizers),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          AvatarsList(usersIds: organizersIds, keepCurrent: true),
          const Icon(Icons.keyboard_arrow_right),
        ]),
        onTap: () async {
          final newOrg = await Navigator.of(context).push(MaterialPageRoute(
              builder: (context) => UserSearch(
                    title: localization.eventEditOrganizers,
                    selectedIds: Set.of(organizersIds),
                    excludedIds: {currentUserId},
                  )));
          if (newOrg != null) {
            cubit.setUsers(
                invitedIds: invitedIds.difference(newOrg),
                organizersIds: (newOrg as Set<int>).union({currentUserId}));
          }
        },
      );
    });
  }
}

class EditGuests extends StatelessWidget {
  const EditGuests({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final currentUser = context.read<UsersBloc>().state.currentUser;
    if (currentUser == null) return const SizedBox.shrink();
    return BlocBuilder<EventEditCubit, EventEditState>(
        builder: (context, state) {
      final organizersIds = state.organizersIds;
      final invitedIds = state.invitedIds.difference(organizersIds);

      final invitedUsers = context
          .read<UsersBloc>()
          .state
          .getUsersFromIds(invitedIds, keepCurrent: false)
          .toList();
      invitedUsers.sort((a, b) => a.fullname
          .toLowerCase()
          .diacriticCompareTo(b.fullname.toLowerCase()));

      final cubit = context.read<EventEditCubit>();

      final invitedChips = invitedUsers
          .map((user) => InputChip(
                avatar: UserAvatar(user.id, radius: 12),
                label: Text(user.fullname),
                onDeleted: user.id == currentUser.id
                    ? null
                    : () => cubit.setUsers(
                        invitedIds: Set.of(invitedIds)..remove(user.id),
                        organizersIds: Set.of(organizersIds)..remove(user.id)),
                labelStyle: Theme.of(context).textTheme.bodySmall,
                deleteIconColor: colors.onSurface,
                showCheckmark: false,
                visualDensity: VisualDensity.compact,
                backgroundColor: colors.primaryContainer,
                side: BorderSide(width: 0.5, color: colors.primary),
                shape: const StadiumBorder(),
              ))
          .toList();

      return Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const Icon(Icons.people),
          title: Text(
              '${state.isGroup ? localization.groupsEditMembers : localization.eventEditInvited} : ${invitedUsers.length}'),
          trailing: const Icon(Icons.keyboard_arrow_right),
          onTap: () async {
            final newInvited = await Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (context) => UserSearch(
                        title: localization.eventEditInvited,
                        selectedIds: Set.of(invitedIds),
                        excludedIds: organizersIds)));
            if (newInvited != null) {
              cubit.setUsers(invitedIds: newInvited);
            }
          },
        ),
        Wrap(spacing: 5, runSpacing: 0, children: invitedChips),
      ]);
    });
  }
}
