import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mocktail/mocktail.dart';
import 'package:multiple_result/multiple_result.dart';

import 'package:app/auth/auth.dart';
import 'package:app/events/events.dart';
import 'package:app/general/global_sync_repository.dart';
import 'package:app/users/users.dart';

class MockAuthRepo extends Mock implements AuthRepository {}

class MockUserRepo extends Mock implements UserRepository {}

class MockEventsRepo extends Mock implements EventsRepository {}

class MockGlobalRepo extends Mock implements GlobalSyncRepository {}

class MockFile extends Mock implements XFile {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late MockAuthRepo authRepo;
  late MockUserRepo userRepo;
  late MockEventsRepo eventsRepo;
  late MockGlobalRepo globalRepo;

  UsersBloc buildBloc() => UsersBloc(
      authRepository: authRepo,
      userRepository: userRepo,
      eventsRepository: eventsRepo,
      globalSyncRepository: globalRepo);

  final user = User(
      id: 1,
      firstname: 'Alice',
      lastname: 'Carol',
      username: '1234',
      createdAt: DateTime.now());
  final user2 = User(
      id: 2,
      firstname: 'Bob',
      lastname: 'Fisher',
      username: '4567',
      createdAt: DateTime.now());

  UsersState seed() => UsersState(currentUser: user);

  const String newUrl = 'newUrl';

  group('UserListenToGlobalSync', () {
    blocTest('emits new states on events from globalSyncRepository.userStream',
        setUp: () {
          authRepo = MockAuthRepo();
          userRepo = MockUserRepo();
          eventsRepo = MockEventsRepo();
          globalRepo = MockGlobalRepo();

          Stream<({User? user, Set<User> usersFromEvents})>
              streamFunc() async* {
            yield (user: user, usersFromEvents: {});
            yield (user: user2, usersFromEvents: {});
            yield (user: null, usersFromEvents: {});
          }

          when(() => globalRepo.userStream).thenAnswer((_) => streamFunc());
        },
        build: buildBloc,
        act: (bloc) => bloc.add(UsersListenToGlobalSync()),
        expect: () => [
              UsersState(currentUser: user),
              UsersState(currentUser: user2),
              const UsersState()
            ],
        verify: (bloc) =>
            {verify(() => globalRepo.userStream.listen(any())).called(1)});
  });

  group('UserEdited', () {
    setUp(() {
      authRepo = MockAuthRepo();
      userRepo = MockUserRepo();
      eventsRepo = MockEventsRepo();
      globalRepo = MockGlobalRepo();
    });
    blocTest('returns error state on failure',
        setUp: () {
          when(() => userRepo.editUser(
                  firstname: any(named: 'firstname'),
                  lastname: any(named: 'lastname'),
                  username: any(named: 'username')))
              .thenAnswer((_) async => Error(Exception('Bad things happened')));
        },
        build: buildBloc,
        seed: seed,
        act: (bloc) => bloc
            .add(const EditUser(username: 'a', firstname: 'b', lastname: 'c')),
        expect: () =>
            [UsersState(currentUser: user, status: UserStatus.editFailed)],
        verify: (bloc) => {
              verify(() => userRepo.editUser(
                  firstname: any(named: 'firstname'),
                  lastname: any(named: 'lastname'),
                  username: any(named: 'username'))).called(1)
            });
    blocTest('returns new user state on success',
        setUp: () {
          when(() => userRepo.editUser(
                  firstname: any(named: 'firstname'),
                  lastname: any(named: 'lastname'),
                  username: any(named: 'username')))
              .thenAnswer((_) async => Success(user2));
        },
        build: buildBloc,
        seed: seed,
        // we purposefuly test that the returned user is that returned by
        // the backend (actual) and not that of the UserEdited event (desired)
        // of course, they should be equal but we prefer to be aware of errors
        act: (bloc) => bloc
            .add(const EditUser(username: 'a', firstname: 'b', lastname: 'c')),
        expect: () => [
              UsersState(
                  currentUser: User(
                      id: user.id,
                      username: user2.username,
                      firstname: user2.firstname,
                      lastname: user2.lastname,
                      createdAt: user.createdAt),
                  status: UserStatus.editSuccessful)
            ],
        verify: (bloc) => {
              verify(() => userRepo.editUser(
                  firstname: any(named: 'firstname'),
                  lastname: any(named: 'lastname'),
                  username: any(named: 'username'))).called(1)
            });
  });

  group('ProfilePictureChanged', () {
    late MockFile file;
    late Future<Result<String, Exception>> Function(
        {required String objectName,
        XFile? file,
        Uint8List? bytes,
        MediaType? mediaType}) uploadFunc;

    setUp(() {
      authRepo = MockAuthRepo();
      userRepo = MockUserRepo();
      eventsRepo = MockEventsRepo();
      globalRepo = MockGlobalRepo();
      file = MockFile();
    });
    blocTest('emits failure state if upload failed',
        setUp: () {
          uploadFunc = (
                  {required String objectName,
                  XFile? file,
                  Uint8List? bytes,
                  MediaType? mediaType}) async =>
              Error(Exception('Too bad'));
        },
        build: buildBloc,
        seed: seed,
        act: (bloc) => bloc.add(
              ChangeProfilePicture(file, uploadFunc: uploadFunc),
            ),
        expect: () => [
              UsersState(
                  currentUser: user, status: UserStatus.pictureChangeFailed)
            ],
        verify: (bloc) => {
              verifyNever(() => userRepo.editUser(
                  firstname: any(named: 'firstname'),
                  lastname: any(named: 'lastname'),
                  username: any(named: 'username')))
            });

    blocTest('emits failure state if upload succeeded and update failed',
        setUp: () {
          uploadFunc = (
                  {required String objectName,
                  XFile? file,
                  Uint8List? bytes,
                  MediaType? mediaType}) async =>
              const Success(newUrl);

          when(() => userRepo.changeProfilePicture(
                imageUrl: any(named: 'imageUrl'),
              )).thenAnswer((_) async => Error(Exception()));
        },
        build: buildBloc,
        seed: seed,
        act: (bloc) =>
            bloc.add(ChangeProfilePicture(file, uploadFunc: uploadFunc)),
        expect: () => [
              UsersState(
                  currentUser: user, status: UserStatus.pictureChangeFailed)
            ],
        verify: (bloc) => {
              verify(() => userRepo.changeProfilePicture(
                  imageUrl: any(named: 'imageUrl'))).called(1)
            });
    blocTest('emits success state with new pic all succeeds',
        setUp: () {
          authRepo = MockAuthRepo();
          userRepo = MockUserRepo();
          eventsRepo = MockEventsRepo();
          globalRepo = MockGlobalRepo();
          file = MockFile();
          uploadFunc = (
                  {required String objectName,
                  XFile? file,
                  Uint8List? bytes,
                  MediaType? mediaType}) async =>
              const Success(newUrl);

          when(() => userRepo.changeProfilePicture(
                imageUrl: any(named: 'imageUrl'),
              )).thenAnswer((_) async => const Success(newUrl));
        },
        build: buildBloc,
        seed: seed,
        act: (bloc) =>
            bloc.add(ChangeProfilePicture(file, uploadFunc: uploadFunc)),
        expect: () => [
              UsersState(
                  currentUser: user.copyWithProfilePic(newUrl),
                  status: UserStatus.pictureChangeSuccessful)
            ],
        verify: (bloc) => {
              verify(() => userRepo.changeProfilePicture(
                  imageUrl: any(named: 'imageUrl'))).called(1)
            });
  });

  group('ProfilePictureDeleted', () {
    late UsersState stateWithPic;
    setUp(() {
      authRepo = MockAuthRepo();
      userRepo = MockUserRepo();
      eventsRepo = MockEventsRepo();
      globalRepo = MockGlobalRepo();
      stateWithPic = UsersState(currentUser: user.copyWithProfilePic(newUrl));
    });
    blocTest('emits failure state if update failed',
        setUp: () {
          when(() => userRepo.deleteProfilePicture())
              .thenAnswer((_) async => Error(Exception()));
        },
        build: buildBloc,
        seed: () => stateWithPic,
        act: (bloc) => bloc.add(ProfilePictureDeleted()),
        expect: () =>
            [stateWithPic.copyWith(status: UserStatus.pictureChangeFailed)],
        verify: (bloc) =>
            {verify(() => userRepo.deleteProfilePicture()).called(1)});
    blocTest('emits new state if update succeeded',
        setUp: () {
          when(() => userRepo.deleteProfilePicture())
              .thenAnswer((_) async => const Success(true));
        },
        build: buildBloc,
        seed: () => stateWithPic,
        act: (bloc) => bloc.add(ProfilePictureDeleted()),
        expect: () =>
            [stateWithPic.copyWith(currentUser: user.copyWithProfilePic(null))],
        verify: (bloc) =>
            {verify(() => userRepo.deleteProfilePicture()).called(1)});
  });
}
