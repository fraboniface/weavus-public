import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:overlay_support/overlay_support.dart';
import 'package:path_provider/path_provider.dart';
import 'package:upgrader/upgrader.dart';

import 'package:app/auth/auth.dart';
import 'package:app/chats/chats.dart';
import 'package:app/events/events.dart';
import 'package:app/expenses/expenses.dart';
import 'package:app/general/general.dart';
import 'package:app/media/media.dart';
import 'package:app/notifications/notifications.dart';
import 'package:app/polls/polls.dart';
import 'package:app/special_chat/special_chat.dart';
import 'package:app/users/users.dart';
import 'package:app/users_events/users_events.dart';

import 'firebase_options.dart';

part 'color_schemes.g.dart';

const secureStorage = FlutterSecureStorage();
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (!kDebugMode) {
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };

    // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  }

  NotificationsService.initialize(debug: kDebugMode);
  UploadService.init();

  final initialRoute =
      await NotificationsService.setRouteFromInitialNotification();

  final router = GoRouter(
      initialLocation: initialRoute,
      navigatorKey: navigatorKey,
      routes: [
        GoRoute(
            path: '/',
            builder: (context, state) => WithForegroundTask(
                child: UpgradeAlert(child: const AuthRouter())),
            routes: [
              GoRoute(
                  name: 'event',
                  path: 'event/:eventId',
                  builder: (context, state) => EventScreen(
                        eventId: int.tryParse(
                                state.pathParameters['eventId'] ?? '-1') ??
                            -1,
                        initialTabIndex: int.tryParse(
                                state.uri.queryParameters['tab'] ?? '0') ??
                            0,
                      )),
              GoRoute(
                  path: 'newevent',
                  builder: (context, state) => EditEvent(isGroup: false)),
              GoRoute(
                  path: 'newgroup',
                  builder: (context, state) => EditEvent(isGroup: true)),
              GoRoute(
                  path: 'profile',
                  builder: (context, state) => const ProfilePage()),
              GoRoute(
                  path: 'special-chat',
                  builder: (context, state) => const SpecialChat()),
              GoRoute(
                  path: 'e/:publicId',
                  builder: (context, state) => LinkedEvent(
                      publicId: state.pathParameters['publicId'] ?? 'null')),
            ]),
      ]);

  HydratedBloc.storage = await HydratedStorage.build(
      storageDirectory: await getApplicationDocumentsDirectory());
  //Bloc.observer = GlobalBlocObserver();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(App(router: router));
}

/// Wrapper around [AppView] whose sole role is to provide it with
/// long-lived repositories and BLoCs.
class App extends StatefulWidget {
  const App({super.key, required this.router});
  final GoRouter router;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final AuthRepository _authRepository;
  late final ChatsRepository _chatsRepository;
  late final EventsRepository _eventsRepository;
  late final ExpensesRepository _expensesRepository;
  late final GlobalSyncRepository _globalSyncRepository;
  late final MediaRepository _mediaRepository;
  late final PollsRepository _pollsRepository;
  late final SpecialChatRepository _specialChatRepository;
  late final UserRepository _userRepository;
  late final UsersEventsRepository _usersEventsRepository;

  @override
  void initState() {
    super.initState();
    _authRepository = AuthRepository();
    _mediaRepository = MediaRepository();
    _chatsRepository = ChatsRepository(mediaRepository: _mediaRepository);
    _eventsRepository = EventsRepository();
    _expensesRepository = ExpensesRepository();
    _globalSyncRepository = GlobalSyncRepository();
    _pollsRepository = PollsRepository();
    _specialChatRepository = SpecialChatRepository();
    _userRepository = UserRepository();
    _usersEventsRepository = UsersEventsRepository();
  }

  @override
  void dispose() {
    _chatsRepository.dispose();
    _eventsRepository.dispose();
    _expensesRepository.dispose();
    _globalSyncRepository.dispose();
    _mediaRepository.dispose();
    _pollsRepository.dispose();
    // other repos are stateless
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
        providers: [
          RepositoryProvider.value(value: _authRepository),
          RepositoryProvider.value(value: _chatsRepository),
          RepositoryProvider.value(value: _eventsRepository),
          RepositoryProvider.value(value: _expensesRepository),
          RepositoryProvider.value(value: _globalSyncRepository),
          RepositoryProvider.value(value: _mediaRepository),
          RepositoryProvider.value(value: _pollsRepository),
          RepositoryProvider.value(value: _specialChatRepository),
          RepositoryProvider.value(value: _userRepository),
          RepositoryProvider.value(value: _usersEventsRepository),
        ],
        child: MultiBlocProvider(providers: [
          BlocProvider(
              create: (context) => AuthBloc(
                  authRepository: context.read<AuthRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => ChatsBloc(
                  chatsRepository: context.read<ChatsRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>(),
                  mediaRepository: context.read<MediaRepository>())),
          BlocProvider(create: (context) => DraftsCubit()),
          BlocProvider(
              create: (context) => EventsBloc(
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => ExpensesBloc(
                  expensesRepository: context.read<ExpensesRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => MediaBloc(
                  mediaRepository: context.read<MediaRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => PollsBloc(
                  pollsRepository: context.read<PollsRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => SpecialChatBloc(
                  specialChatRepository: context.read<SpecialChatRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => UsersBloc(
                  authRepository: context.read<AuthRepository>(),
                  userRepository: context.read<UserRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
          BlocProvider(
              create: (context) => UsersEventsBloc(
                  usersEventsRepository: context.read<UsersEventsRepository>(),
                  eventsRepository: context.read<EventsRepository>(),
                  globalSyncRepository: context.read<GlobalSyncRepository>())),
        ], child: AppView(router: widget.router)));
  }
}

/// Main [MaterialApp] widget.
/// Wrapped in [OverlaySupport] to display foreground notifications.
class AppView extends StatefulWidget {
  const AppView({super.key, required this.router});
  final GoRouter router;

  @override
  State<AppView> createState() => _AppViewState();
}

class _AppViewState extends State<AppView> {
  @override
  void initState() {
    super.initState();
    NotificationsService.setListeners();
    _startBlocListeners(context);
  }

  @override
  Widget build(BuildContext context) {
    const poppins = TextStyle(fontFamily: 'Poppins');
    return OverlaySupport(
        child: BlocSelector<UsersBloc, UsersState, ThemeMode>(
            selector: (state) => state.themeMode,
            builder: (context, themeMode) => MaterialApp.router(
                title: 'Weavus',
                debugShowCheckedModeBanner: false,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                themeMode: themeMode,
                theme: ThemeData(
                    useMaterial3: true,
                    colorScheme: lightColorScheme,
                    fontFamily: 'Open Sans',
                    badgeTheme: const BadgeThemeData(
                        backgroundColor: Color(0xFFB63A3A)),
                    cardTheme: CardTheme(
                        surfaceTintColor: lightColorScheme.surfaceTint),
                    textTheme: const TextTheme(
                        titleLarge: poppins,
                        titleMedium: poppins,
                        titleSmall: poppins,
                        headlineMedium: poppins,
                        headlineSmall: poppins)),
                darkTheme: ThemeData(
                    useMaterial3: true,
                    colorScheme: darkColorScheme,
                    fontFamily: 'Open Sans',
                    badgeTheme: const BadgeThemeData(
                        backgroundColor: Color(0xFFB63A3A), textColor: myWhite),
                    cardTheme: CardTheme(
                        surfaceTintColor: darkColorScheme.surfaceTint),
                    textTheme: const TextTheme(
                        titleLarge: poppins,
                        titleMedium: poppins,
                        titleSmall: poppins,
                        headlineMedium: poppins,
                        headlineSmall: poppins)),
                routerConfig: widget.router)));
  }

  /// Triggers the BLoC events that will make the BLoCs listen to
  /// streams emitted from the reactive repositories they depend on.
  void _startBlocListeners(BuildContext context) {
    final chatsBloc = context.read<ChatsBloc>();
    chatsBloc.add(ChatsListenToGlobalSync());
    chatsBloc.add(ChatsListenToEventSync());
    chatsBloc.add(ChatsListenToNotifications());
    chatsBloc.add(ChatsListenToReactions());

    final eventsBloc = context.read<EventsBloc>();
    eventsBloc.add(EventsListenToGlobalSync());
    eventsBloc.add(EventsListenToNotifications());

    final expensesBloc = context.read<ExpensesBloc>();
    expensesBloc.add(ExpensesListenToGlobalSync());
    expensesBloc.add(ExpensesListenToEventSync());
    expensesBloc.add(ExpensesListenToNotifications());

    final mediaBloc = context.read<MediaBloc>();
    mediaBloc.add(MediaListenToGlobalSync());
    mediaBloc.add(MediaListenToEventSync());
    mediaBloc.add(MediaListenToNotifications());

    final pollsBloc = context.read<PollsBloc>();
    pollsBloc.add(PollsListenToGlobalSync());
    pollsBloc.add(PollsListenToEventSync());
    pollsBloc.add(PollsListenToPollsStream());
    pollsBloc.add(PollsListenToOptionsStream());
    pollsBloc.add(PollsListenToVotesStream());

    final specialChatBloc = context.read<SpecialChatBloc>();
    specialChatBloc.add(SpecialChatListenToGlobalSync());
    specialChatBloc.add(SpecialChatListenToNotifications());

    final usersBloc = context.read<UsersBloc>();
    usersBloc.add(UsersListenToAuth());
    usersBloc.add(UsersListenToGlobalSync());
    usersBloc.add(UsersListenToEventSync());

    final usersEventsBloc = context.read<UsersEventsBloc>();
    usersEventsBloc.add(UsersEventsListenToGlobalSync());
    usersEventsBloc.add(UsersEventsListenToUserSet());
    usersEventsBloc.add(UsersEventsListenToEventSync());
  }
}
