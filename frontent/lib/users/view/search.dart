import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/users/users.dart';

class UserSearch extends StatefulWidget {
  const UserSearch(
      {super.key,
      required this.title,
      required this.selectedIds,
      this.excludedIds = const {}});
  final String title;
  final Set<int> selectedIds;
  final Set<int> excludedIds;

  @override
  State<UserSearch> createState() => _UserSearchState();
}

class _UserSearchState extends State<UserSearch> {
  final _controller = TextEditingController();
  String _query = '';
  late Set<int> _selectedIds;
  final Set<int> _selectedGroups = {};

  @override
  void initState() {
    super.initState();
    _selectedIds = widget.selectedIds;
    _controller.addListener(_queryListener);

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

  void _queryListener() {
    setState(() {
      _query = _controller.text;
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_queryListener);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context)!;
    final screenSize = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Builder(builder: (context) {
        final usersState = context.watch<UsersBloc>().state;
        final groups = context
            .select<EventsBloc, List<Event>>((bloc) => bloc.state.groups);
        if (usersState.contacts.isEmpty) {
          return Center(
              child: Padding(
            padding: const EdgeInsets.all(30),
            child: Text(
              loc.contactsPlaceholder,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
          ));
        }
        final results =
            usersState.searchContacts(_query, toExclude: widget.excludedIds);
        return CustomScrollView(slivers: [
          if (groups.isNotEmpty)
            SliverToBoxAdapter(
                child: Padding(
                    padding: const EdgeInsets.only(left: 15, top: 15),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          loc.groupsTabTitle,
                          style: theme.textTheme.titleLarge,
                        )))),
          if (groups.isNotEmpty)
            SliverToBoxAdapter(
                child: SizedBox(
                    height: screenSize.height / 6,
                    child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: groups.length,
                        itemBuilder: (context, index) {
                          final group = groups[index];
                          final selected = _selectedGroups.contains(group.id);
                          var textStyle = theme.textTheme.bodySmall;
                          if (selected) {
                            textStyle = textStyle?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.primary);
                          }
                          return SizedBox.square(
                              dimension: screenSize.width / 4.5,
                              child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: GestureDetector(
                                      onTap: () {
                                        var usersIds = <int>[
                                          for (var u in group.users) u.id
                                        ];
                                        setState(() {
                                          if (selected) {
                                            _selectedGroups.remove(group.id);
                                            _selectedIds.removeAll(usersIds);
                                          } else {
                                            _selectedGroups.add(group.id);
                                            _selectedIds.addAll(usersIds);
                                          }
                                        });
                                      },
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Expanded(
                                              child: EventLeadingWidget(
                                            eventId: group.id,
                                            radius: 35,
                                          )),
                                          Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                Text(
                                                  "\n\n",
                                                  style: textStyle,
                                                ),
                                                Text(
                                                  group.title,
                                                  textAlign: TextAlign.center,
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: textStyle,
                                                )
                                              ])
                                        ],
                                      ))));
                        }))),
          if (groups.isNotEmpty)
            SliverToBoxAdapter(
                child: Padding(
                    padding: const EdgeInsets.only(left: 15, top: 15),
                    child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          loc.contacts,
                          style: theme.textTheme.titleLarge,
                        )))),
          const SliverPadding(padding: EdgeInsets.all(5)),
          SliverAppBar(
              automaticallyImplyLeading: false,
              floating: true,
              snap: true,
              backgroundColor: Colors.transparent,
              title: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: TextField(
                  controller: _controller,
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  decoration: InputDecoration(
                      isDense: true,
                      hintText: loc.search,
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest,
                      contentPadding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      border: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(25))),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => _controller.clear(),
                      )),
                ),
              )),
          SliverList.builder(
              itemCount: results.length,
              itemBuilder: (context, index) {
                final user = results[index];
                bool isAdded = _selectedIds.contains(user.id);
                return ListTile(
                    leading: UserAvatar(user.id),
                    subtitle: widget.excludedIds.contains(user.id)
                        ? Text(loc.organizer)
                        : null,
                    title: Text(user.fullname),
                    trailing: Checkbox(
                      value: isAdded,
                      onChanged: (_) {
                        setState(() {
                          isAdded
                              ? _selectedIds.remove(user.id)
                              : _selectedIds.add(user.id);
                        });
                      },
                    ));
              }),
          SliverPadding(padding: EdgeInsets.only(bottom: screenSize.height / 5))
        ]);
      }),
      floatingActionButton: FloatingActionButton(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          onPressed: () {
            Navigator.pop(context, _selectedIds);
          },
          child: const Icon(Icons.check)),
    );
  }
}
