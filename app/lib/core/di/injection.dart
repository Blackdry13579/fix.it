import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/admin/data/admin_repository_impl.dart';
import '../../features/admin/domain/admin_repository.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/datasources/social_identity_provider.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/categories/data/datasources/categories_remote_datasource.dart';
import '../../features/categories/data/repositories/categories_repository_impl.dart';
import '../../features/categories/domain/repositories/categories_repository.dart';
import '../../features/categories/domain/usecases/categories_usecases.dart';
import '../../features/categories/presentation/bloc/categories_bloc.dart';
import '../../features/notifications/data/datasources/notifications_remote_datasource.dart';
import '../../features/notifications/data/repositories/notifications_repository_impl.dart';
import '../../features/notifications/domain/repositories/notifications_repository.dart';
import '../../features/notifications/domain/usecases/notifications_usecases.dart';
import '../../features/notifications/presentation/bloc/notifications_bloc.dart';
import '../../features/places/data/datasources/places_remote_datasource.dart';
import '../../features/places/data/repositories/places_repository_impl.dart';
import '../../features/places/domain/repositories/places_repository.dart';
import '../../features/places/domain/usecases/places_usecases.dart';
import '../../features/places/presentation/bloc/places_bloc.dart';
import '../../features/profile/presentation/cubit/settings_cubit.dart';
import '../../features/profile/domain/notification_preference_repository.dart';
import '../../features/profile/data/notification_preference_repository_impl.dart';
import '../../features/stats/data/datasources/stats_remote_datasource.dart';
import '../../features/stats/data/repositories/stats_repository_impl.dart';
import '../../features/stats/domain/repositories/stats_repository.dart';
import '../../features/stats/domain/usecases/get_stats.dart';
import '../../features/stats/presentation/bloc/stats_bloc.dart';
import '../../features/technicians/data/datasources/technicians_remote_datasource.dart';
import '../../features/technicians/data/repositories/technicians_repository_impl.dart';
import '../../features/technicians/domain/repositories/technicians_repository.dart';
import '../../features/technicians/domain/usecases/technicians_usecases.dart';
import '../../features/technicians/presentation/bloc/technicians_bloc.dart';
import '../../features/tickets/data/datasources/photos_remote_datasource.dart';
import '../../features/tickets/data/datasources/tickets_local_datasource.dart';
import '../../features/tickets/data/datasources/tickets_remote_datasource.dart';
import '../../features/tickets/data/repositories/photos_repository_impl.dart';
import '../../features/tickets/data/repositories/mock_photos_repository.dart';
import '../../features/tickets/data/repositories/tickets_repository_impl.dart';
import '../../features/tickets/domain/repositories/photos_repository.dart';
import '../../features/tickets/domain/repositories/tickets_repository.dart';
import '../../features/tickets/domain/usecases/tickets_usecases.dart';
import '../../features/tickets/domain/usecases/upload_photo.dart';
import '../../features/tickets/presentation/bloc/report_bloc.dart';
import '../../features/tickets/presentation/bloc/ticket_detail_bloc.dart';
import '../../features/tickets/presentation/bloc/tickets_bloc.dart';
import '../config/app_config.dart';
import '../location/geo_location_service.dart';
import '../location/location_service.dart';
import '../network/dio_client.dart';
import '../network/mock/mock_store.dart';
import '../storage/token_storage.dart';

/// Le « localisateur de services » : un seul endroit où l'on assemble toutes les pièces de l'app.
final GetIt sl = GetIt.instance;

/// À appeler une seule fois, avant `runApp`.
Future<void> configureDependencies() async {
  // --- Base : stockage des jetons, serveur de démonstration, réseau, position.
  sl.registerLazySingleton<TokenStorage>(
    () => AppConfig.useMock
        ? MemoryTokenStorage()
        : SecureTokenStorage(const FlutterSecureStorage()),
  );
  sl.registerLazySingleton<MockStore>(MockStore.new);
  sl.registerLazySingleton<Dio>(
    () => createDio(
      tokenStorage: sl<TokenStorage>(),
      mockStore: sl<MockStore>(),
      // Session expirée : on prévient le AuthBloc (créé plus tard, d'où l'appel différé).
      onSessionExpired: () => sl<AuthBloc>().add(const AuthSessionExpired()),
    ),
  );
  // Position : GPS de l'appareil avec la vraie API, position simulée avec le
  // serveur de démonstration intégré (les tests n'ont pas besoin de GPS).
  sl.registerLazySingleton<LocationService>(
    () =>
        AppConfig.useMock ? FakeLocationService() : const GeoLocationService(),
  );
  sl.registerSingleton<SharedPreferences>(
    await SharedPreferences.getInstance(),
  );

  // --- Accès aux données (datasources) et dépôts (repositories).
  sl.registerLazySingleton<AdminRepository>(
    () => AdminRepositoryImpl(sl<Dio>()),
  );
  sl.registerLazySingleton(() => AuthRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton(() => SocialIdentityProvider());
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl(), sl<TokenStorage>(), sl()),
  );

  sl.registerLazySingleton(() => TicketsRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton(
    () => TicketsLocalDataSource(sl<SharedPreferences>()),
  );
  sl.registerLazySingleton<TicketsRepository>(
    () => TicketsRepositoryImpl(sl(), sl()),
  );

  sl.registerLazySingleton(() => PhotosRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<PhotosRepository>(
    () => AppConfig.useMock
        ? const MockPhotosRepository()
        : PhotosRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => NotificationsRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<NotificationPreferenceRepository>(
    () => NotificationPreferenceRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<NotificationsRepository>(
    () => NotificationsRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => PlacesRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<PlacesRepository>(() => PlacesRepositoryImpl(sl()));

  sl.registerLazySingleton(() => CategoriesRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<CategoriesRepository>(
    () => CategoriesRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => TechniciansRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<TechniciansRepository>(
    () => TechniciansRepositoryImpl(sl()),
  );

  sl.registerLazySingleton(() => StatsRemoteDataSource(sl<Dio>()));
  sl.registerLazySingleton<StatsRepository>(() => StatsRepositoryImpl(sl()));

  // --- Cas d'usage : une action = une classe.
  sl
    ..registerLazySingleton(() => RestoreSession(sl()))
    ..registerLazySingleton(() => Login(sl()))
    ..registerLazySingleton(() => Register(sl()))
    ..registerLazySingleton(() => SocialLogin(sl()))
    ..registerLazySingleton(() => UpdateProfile(sl()))
    ..registerLazySingleton(() => Logout(sl()))
    ..registerLazySingleton(() => GetTickets(sl()))
    ..registerLazySingleton(() => GetCachedTickets(sl()))
    ..registerLazySingleton(() => StartTicketsCacheSession(sl()))
    ..registerLazySingleton(() => CacheTickets(sl()))
    ..registerLazySingleton(() => ClearTicketsCache(sl()))
    ..registerLazySingleton(() => GetTicket(sl()))
    ..registerLazySingleton(() => CreateTicket(sl()))
    ..registerLazySingleton(() => UploadPhoto(sl()))
    ..registerLazySingleton(() => FindDuplicates(sl()))
    ..registerLazySingleton(() => AddPlusOne(sl()))
    ..registerLazySingleton(() => AssignTicket(sl()))
    ..registerLazySingleton(() => StartTicket(sl()))
    ..registerLazySingleton(() => CloseTicket(sl()))
    ..registerLazySingleton(() => BlockTicket(sl()))
    ..registerLazySingleton(() => UnblockTicket(sl()))
    ..registerLazySingleton(() => AddComment(sl()))
    ..registerLazySingleton(() => AddBlockMessage(sl()))
    ..registerLazySingleton(() => GetNotifications(sl()))
    ..registerLazySingleton(() => MarkNotificationRead(sl()))
    ..registerLazySingleton(() => MarkAllNotificationsRead(sl()))
    ..registerLazySingleton(() => GetPlaces(sl()))
    ..registerLazySingleton(() => FindNearestPlace(sl()))
    ..registerLazySingleton(() => CreatePlace(sl()))
    ..registerLazySingleton(() => UpdatePlace(sl()))
    ..registerLazySingleton(() => DeletePlace(sl()))
    ..registerLazySingleton(() => AddRoom(sl()))
    ..registerLazySingleton(() => UpdateRoom(sl()))
    ..registerLazySingleton(() => DeleteRoom(sl()))
    ..registerLazySingleton(() => GetCategories(sl()))
    ..registerLazySingleton(() => CreateCategory(sl()))
    ..registerLazySingleton(() => UpdateCategory(sl()))
    ..registerLazySingleton(() => DeleteCategory(sl()))
    ..registerLazySingleton(() => GetTechnicians(sl()))
    ..registerLazySingleton(() => GetPeople(sl()))
    ..registerLazySingleton(() => GetTechnicianDetail(sl()))
    ..registerLazySingleton(() => CreateTechnician(sl()))
    ..registerLazySingleton(() => ChangeUserRole(sl()))
    ..registerLazySingleton(() => GetStats(sl()));

  // --- Blocs valables pour toute l'app (un seul exemplaire, créé au premier besoin).
  sl
    ..registerLazySingleton(
      () => AuthBloc(
        restoreSession: sl(),
        login: sl(),
        register: sl(),
        socialLogin: sl(),
        updateProfile: sl(),
        logout: sl(),
        clearTicketsCache: sl(),
      ),
    )
    ..registerLazySingleton(
      () => TicketsBloc(
        sl(),
        getCachedTickets: sl(),
        startCacheSession: sl(),
        cacheTickets: sl(),
      ),
    )
    ..registerLazySingleton(
      () => NotificationsBloc(
        getNotifications: sl(),
        markRead: sl(),
        markAllRead: sl(),
      ),
    )
    ..registerLazySingleton(
      () => PlacesBloc(
        getPlaces: sl(),
        createPlace: sl(),
        updatePlace: sl(),
        deletePlace: sl(),
        addRoom: sl(),
        updateRoom: sl(),
        deleteRoom: sl(),
      ),
    )
    ..registerLazySingleton(
      () => CategoriesBloc(
        getCategories: sl(),
        createCategory: sl(),
        updateCategory: sl(),
        deleteCategory: sl(),
      ),
    )
    ..registerLazySingleton(
      () => TechniciansBloc(
        getTechnicians: sl(),
        getPeople: sl(),
        getDetail: sl(),
        createTechnician: sl(),
        changeUserRole: sl(),
      ),
    )
    ..registerLazySingleton(() => SettingsCubit(sl<SharedPreferences>()));

  // --- Blocs d'un seul écran : un nouvel exemplaire à chaque ouverture.
  sl
    ..registerFactory(() => StatsBloc(sl()))
    ..registerFactory(
      () => ReportBloc(
        locationService: sl(),
        findNearestPlace: sl(),
        findDuplicates: sl(),
        addPlusOne: sl(),
        uploadPhoto: sl(),
        createTicket: sl(),
      ),
    )
    ..registerFactoryParam<TicketDetailBloc, String, void>(
      (ticketId, _) => TicketDetailBloc(
        ticketId: ticketId,
        getTicket: sl(),
        addComment: sl(),
        addPlusOne: sl(),
        assignTicket: sl(),
        startTicket: sl(),
        closeTicket: sl(),
        blockTicket: sl(),
        unblockTicket: sl(),
        addBlockMessage: sl(),
      ),
    );
}
