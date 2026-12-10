import 'package:bloc_test/bloc_test.dart';
import 'package:fixit_app/core/error/failure.dart';
import 'package:fixit_app/core/result/result.dart';
import 'package:fixit_app/features/categories/domain/entities/category.dart';
import 'package:fixit_app/features/categories/domain/repositories/categories_repository.dart';
import 'package:fixit_app/features/categories/domain/usecases/categories_usecases.dart';
import 'package:fixit_app/features/categories/presentation/bloc/categories_bloc.dart';
import 'package:fixit_app/features/notifications/domain/entities/app_notification.dart';
import 'package:fixit_app/features/notifications/domain/repositories/notifications_repository.dart';
import 'package:fixit_app/features/notifications/domain/usecases/notifications_usecases.dart';
import 'package:fixit_app/features/notifications/presentation/bloc/notifications_bloc.dart';
import 'package:fixit_app/features/places/domain/entities/place.dart';
import 'package:fixit_app/features/places/domain/repositories/places_repository.dart';
import 'package:fixit_app/features/places/domain/usecases/places_usecases.dart';
import 'package:fixit_app/features/places/presentation/bloc/places_bloc.dart';
import 'package:fixit_app/features/profile/presentation/cubit/settings_cubit.dart';
import 'package:fixit_app/features/stats/domain/entities/stats_data.dart';
import 'package:fixit_app/features/stats/domain/repositories/stats_repository.dart';
import 'package:fixit_app/features/stats/domain/usecases/get_stats.dart';
import 'package:fixit_app/features/stats/presentation/bloc/stats_bloc.dart';
import 'package:fixit_app/features/technicians/domain/entities/technician.dart';
import 'package:fixit_app/features/technicians/domain/repositories/technicians_repository.dart';
import 'package:fixit_app/features/technicians/domain/usecases/technicians_usecases.dart';
import 'package:fixit_app/features/technicians/presentation/bloc/technicians_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class CategoriesRepo extends Mock implements CategoriesRepository {}

class NotificationsRepo extends Mock implements NotificationsRepository {}

class PlacesRepo extends Mock implements PlacesRepository {}

class StatsRepo extends Mock implements StatsRepository {}

class TechniciansRepo extends Mock implements TechniciansRepository {}

void main() {
  const failure = NetworkFailure();
  const category = Category(
    id: 'c',
    name: 'Eau',
    icon: 'water',
    art: 'water',
    isOther: false,
  );
  const place = Place(id: 'p', name: 'Bloc A', kind: 'Bâtiment', rooms: []);
  final notification = AppNotification(
    id: 'n',
    icon: 'bell',
    text: 'Panne',
    createdAt: DateTime(2026),
    unread: true,
  );
  const stats = StatsData(
    days: 30,
    total: 2,
    resolutionRate: 50,
    averageResolutionHours: 2,
    byPlace: {'A': 2},
    byCategory: {'Eau': 2},
  );

  group('catégories', () {
    late CategoriesRepo repo;
    setUp(() => repo = CategoriesRepo());
    CategoriesBloc build() => CategoriesBloc(
      getCategories: GetCategories(repo),
      createCategory: CreateCategory(repo),
      updateCategory: UpdateCategory(repo),
      deleteCategory: DeleteCategory(repo),
    );
    blocTest<CategoriesBloc, CategoriesState>(
      'chargement réussi',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => const Ok([category])),
      build: build,
      act: (b) => b.add(const CategoriesRequested()),
      expect: () => [
        const CategoriesState(status: LoadStatus.loading),
        const CategoriesState(status: LoadStatus.loaded, items: [category]),
      ],
    );
    blocTest<CategoriesBloc, CategoriesState>(
      'échec de chargement conservé pour réessai',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => const Err(failure)),
      build: build,
      act: (b) => b.add(const CategoriesRequested()),
      expect: () => [
        const CategoriesState(status: LoadStatus.loading),
        const CategoriesState(status: LoadStatus.failure, failure: failure),
      ],
    );
  });

  group('lieux', () {
    late PlacesRepo repo;
    setUp(() => repo = PlacesRepo());
    PlacesBloc build() => PlacesBloc(
      getPlaces: GetPlaces(repo),
      createPlace: CreatePlace(repo),
      updatePlace: UpdatePlace(repo),
      deletePlace: DeletePlace(repo),
      addRoom: AddRoom(repo),
      updateRoom: UpdateRoom(repo),
      deleteRoom: DeleteRoom(repo),
    );
    blocTest<PlacesBloc, PlacesState>(
      'chargement réussi',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => const Ok([place])),
      build: build,
      act: (b) => b.add(const PlacesRequested()),
      expect: () => [
        const PlacesState(status: LoadStatus.loading),
        const PlacesState(status: LoadStatus.loaded, items: [place]),
      ],
    );
    blocTest<PlacesBloc, PlacesState>(
      'échec de chargement conservé pour réessai',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => const Err(failure)),
      build: build,
      act: (b) => b.add(const PlacesRequested()),
      expect: () => [
        const PlacesState(status: LoadStatus.loading),
        const PlacesState(status: LoadStatus.failure, failure: failure),
      ],
    );
    blocTest<PlacesBloc, PlacesState>(
      'transmet les coordonnées du bâtiment au dépôt',
      setUp: () => when(
        () => repo.create(
          name: 'Lieu réel',
          kind: 'Bâtiment',
          latitude: 12.3,
          longitude: -1.5,
        ),
      ).thenAnswer((_) async => const Ok(place)),
      build: build,
      act: (bloc) => bloc.add(
        const PlaceSaved(
          name: 'Lieu réel',
          kind: 'Bâtiment',
          latitude: 12.3,
          longitude: -1.5,
        ),
      ),
      verify: (_) => verify(
        () => repo.create(
          name: 'Lieu réel',
          kind: 'Bâtiment',
          latitude: 12.3,
          longitude: -1.5,
        ),
      ).called(1),
    );
  });

  group('notifications', () {
    late NotificationsRepo repo;
    setUp(() => repo = NotificationsRepo());
    NotificationsBloc build() => NotificationsBloc(
      getNotifications: GetNotifications(repo),
      markRead: MarkNotificationRead(repo),
      markAllRead: MarkAllNotificationsRead(repo),
    );
    blocTest<NotificationsBloc, NotificationsState>(
      'chargement et nombre de notifications non lues',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => Ok([notification])),
      build: build,
      act: (b) => b.add(const NotificationsRequested()),
      verify: (b) {
        expect(b.state.status, LoadStatus.loaded);
        expect(b.state.unreadCount, 1);
      },
    );
    blocTest<NotificationsBloc, NotificationsState>(
      'échec de chargement',
      setUp: () =>
          when(() => repo.list()).thenAnswer((_) async => const Err(failure)),
      build: build,
      act: (b) => b.add(const NotificationsRequested()),
      expect: () => [
        const NotificationsState(status: LoadStatus.loading),
        const NotificationsState(status: LoadStatus.failure, failure: failure),
      ],
    );
    blocTest<NotificationsBloc, NotificationsState>(
      'ouvrir marque la notification lue et appelle le dépôt',
      setUp: () => when(
        () => repo.markRead('n'),
      ).thenAnswer((_) async => const Ok(null)),
      build: build,
      seed: () =>
          NotificationsState(status: LoadStatus.loaded, items: [notification]),
      act: (b) => b.add(const NotificationOpened('n')),
      verify: (b) {
        expect(b.state.unreadCount, 0);
        verify(() => repo.markRead('n')).called(1);
      },
    );
  });

  group('statistiques', () {
    late StatsRepo repo;
    setUp(() => repo = StatsRepo());
    blocTest<StatsBloc, StatsState>(
      'charge la période sélectionnée',
      setUp: () => when(
        () => repo.load(days: 30),
      ).thenAnswer((_) async => const Ok(stats)),
      build: () => StatsBloc(GetStats(repo)),
      act: (b) => b.add(const StatsRequested(30)),
      expect: () => [
        const StatsState(status: LoadStatus.loading, days: 30),
        const StatsState(status: LoadStatus.loaded, days: 30, data: stats),
      ],
    );
    blocTest<StatsBloc, StatsState>(
      'signale l’échec de la période sélectionnée',
      setUp: () => when(
        () => repo.load(days: 30),
      ).thenAnswer((_) async => const Err(failure)),
      build: () => StatsBloc(GetStats(repo)),
      act: (b) => b.add(const StatsRequested(30)),
      expect: () => [
        const StatsState(status: LoadStatus.loading, days: 30),
        const StatsState(
          status: LoadStatus.failure,
          days: 30,
          failure: failure,
        ),
      ],
    );
  });

  group('techniciens', () {
    late TechniciansRepo repo;
    setUp(() => repo = TechniciansRepo());
    TechniciansBloc build() => TechniciansBloc(
      getTechnicians: GetTechnicians(repo),
      getPeople: GetPeople(repo),
      getDetail: GetTechnicianDetail(repo),
      createTechnician: CreateTechnician(repo),
      changeUserRole: ChangeUserRole(repo),
    );
    blocTest<TechniciansBloc, TechniciansState>(
      'charge techniciens et comptes',
      setUp: () {
        when(
          () => repo.list(),
        ).thenAnswer((_) async => const Ok(<Technician>[]));
        when(
          () => repo.people(),
        ).thenAnswer((_) async => const Ok(<Technician>[]));
      },
      build: build,
      act: (b) => b.add(const TechniciansRequested()),
      expect: () => [
        const TechniciansState(status: LoadStatus.loading),
        const TechniciansState(status: LoadStatus.loaded),
      ],
    );
    blocTest<TechniciansBloc, TechniciansState>(
      'signale l’échec du chargement technicien',
      setUp: () {
        when(() => repo.list()).thenAnswer((_) async => const Err(failure));
        when(
          () => repo.people(),
        ).thenAnswer((_) async => const Ok(<Technician>[]));
      },
      build: build,
      act: (b) => b.add(const TechniciansRequested()),
      expect: () => [
        const TechniciansState(status: LoadStatus.loading),
        const TechniciansState(status: LoadStatus.failure),
      ],
    );
    blocTest<TechniciansBloc, TechniciansState>(
      'refuse les données invalides avant création',
      build: build,
      act: (b) => b.add(
        const TechnicianCreated(name: '', email: 'incorrect', specialties: []),
      ),
      verify: (b) {
        expect(
          b.state.fieldErrors.keys,
          containsAll(['name', 'email', 'specialties']),
        );
        verifyNever(
          () => repo.create(
            name: any(named: 'name'),
            email: any(named: 'email'),
            specialties: any(named: 'specialties'),
          ),
        );
      },
    );
  });

  blocTest<SettingsCubit, SettingsState>(
    'réglages : marquer la présentation vue',
    build: SettingsCubit.new,
    act: (c) {
      c.markOnboardingSeen();
    },
    expect: () => [const SettingsState(seenOnboarding: true)],
  );
}
