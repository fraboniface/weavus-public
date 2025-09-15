import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/events/events.dart';
import 'package:app/media/media.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';
import 'package:app/utils.dart';

class GeneralGallery extends StatelessWidget {
  const GeneralGallery({super.key});

  final int _elementsPerRow = 5;
  final double _spacing = 3;

  @override
  Widget build(BuildContext context) {
    return Builder(builder: (context) {
      final eventsState = context.watch<EventsBloc>().state;
      final mediaState = context.watch<MediaBloc>().state;
      final userEvents = context.select<UsersEventsBloc, Map<int, UserEvent>>(
          (bloc) => bloc.state.userEvents);

      final datedEventsWithMedia = eventsState.events.values.toList()
        ..removeWhere((event) {
          if (!event.hasDate) return true;
          if (userEvents[event.id]?.hideEvent == true) return true;
          var gallery = mediaState.galleries[event.id];
          if (gallery?.isEmpty ?? true) return true;
          if (gallery!.values
              .where((m) => !m.inMessage && m.id != event.coverMediaId)
              .isEmpty) return true;
          return false;
        });

      datedEventsWithMedia.sort(
        (a, b) => b.start!.compareTo(a.start!),
      );

      /// The two ColoredBox are required for the AppBar to look good
      /// when background and surface color are different.
      return ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: SafeArea(
              bottom: false,
              child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: CustomScrollView(
                      physics: const BouncingScrollPhysics(),
                      slivers: [
                        SliverAppBar(
                          automaticallyImplyLeading: false,
                          title: Text(AppLocalizations.of(context)!.galleryTab),
                          actions: const [
                            Padding(
                                padding: EdgeInsets.only(right: 15),
                                child: ProfilePageButton())
                          ],
                        ),
                        datedEventsWithMedia.isEmpty
                            ? SliverFillRemaining(
                                child: Center(
                                    child: Padding(
                                        padding: const EdgeInsets.all(50),
                                        child: Text(
                                            AppLocalizations.of(context)!
                                                .generalGalleryPlaceholder,
                                            style: Theme.of(context)
                                                .textTheme
                                                .bodyLarge,
                                            textAlign: TextAlign.center))))
                            : SliverList.builder(
                                itemCount: datedEventsWithMedia.length,
                                itemBuilder: (context, index) {
                                  final event = datedEventsWithMedia[index];
                                  return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ListTile(
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                    horizontal: 10,
                                                    vertical: 0),
                                            onTap: () => openEvent(
                                                context, event.id,
                                                initialTabIndex: 4),
                                            title: Text(event.title,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .titleMedium),
                                            trailing: const Icon(
                                                Icons.keyboard_arrow_right)),
                                        SizedBox(
                                            height: _getHeight(
                                                context,
                                                mediaState
                                                    .galleries[event.id]!.values
                                                    .where((m) => !m.inMessage)
                                                    .length),
                                            child: EventGallery(
                                                eventId: event.id,
                                                crossAxisCount: _elementsPerRow,
                                                spacing: _spacing,
                                                inGeneralGallery: true)),
                                        index < datedEventsWithMedia.length - 1
                                            ? const Padding(
                                                padding: EdgeInsets.all(15))
                                            : const Padding(
                                                padding: EdgeInsets.only(
                                                    bottom:
                                                        kBottomNavigationBarHeight)),
                                      ]);
                                })
                      ]))));
    });
  }

  double _getHeight(BuildContext context, int galleryLength) {
    double screenSize = MediaQuery.of(context).size.width;
    double squareSize =
        (screenSize - _spacing * (_elementsPerRow - 1)) / _elementsPerRow;
    int numRows = (galleryLength / _elementsPerRow).ceil();
    double height = squareSize * numRows + _spacing * (numRows - 1);
    return height;
  }
}
