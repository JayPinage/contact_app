import 'package:get_it/get_it.dart';

import '../../data/datasources/contact_local_datasource.dart';
import '../../data/datasources/contact_remote_datasource.dart';
import '../../data/repositories/contact_repository_impl.dart';
import '../../domain/repositories/contact_repository.dart';
import '../../domain/usecases/create_contact.dart';
import '../../domain/usecases/delete_contact.dart';
import '../../domain/usecases/get_contacts.dart';
import '../../domain/usecases/search_contacts.dart';
import '../../domain/usecases/sync_contacts.dart';
import '../../domain/usecases/update_contact.dart';
import '../../presentation/bloc/contacts_bloc.dart';
import '../../sync/sync_manager.dart';
import '../../sync/sync_queue.dart';
import '../database/app_database.dart';
import '../network/dio_client.dart';
import '../network/network_info.dart';

final sl = GetIt.instance;

Future<void> initServiceLocator() async {
  // Core
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());
  sl.registerLazySingleton<DioClient>(() => DioClient());
  sl.registerLazySingleton<NetworkInfo>(() => NetworkInfoImpl());

  // Data sources
  sl.registerLazySingleton<ContactLocalDataSource>(
    () => ContactLocalDataSourceImpl(sl()),
  );
  sl.registerLazySingleton<ContactRemoteDataSource>(
    () => ContactRemoteDataSourceImpl(sl()),
  );

  // Sync
  sl.registerLazySingleton<SyncQueue>(() => SyncQueueImpl(sl()));
  sl.registerLazySingleton<SyncManager>(
    () => SyncManager(
      syncQueue: sl(),
      localDataSource: sl(),
      remoteDataSource: sl(),
      networkInfo: sl(),
    ),
  );

  // Repository
  sl.registerLazySingleton<ContactRepository>(
    () => ContactRepositoryImpl(
      localDataSource: sl(),
      remoteDataSource: sl(),
      syncQueue: sl(),
      syncManager: sl(),
      networkInfo: sl(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => GetContacts(sl()));
  sl.registerLazySingleton(() => SearchContacts(sl()));
  sl.registerLazySingleton(() => CreateContact(sl()));
  sl.registerLazySingleton(() => UpdateContact(sl()));
  sl.registerLazySingleton(() => DeleteContact(sl()));
  sl.registerLazySingleton(() => SyncContacts(sl()));

  // BLoC
  sl.registerFactory(
    () => ContactsBloc(
      getContacts: sl(),
      searchContacts: sl(),
      createContact: sl(),
      updateContact: sl(),
      deleteContact: sl(),
      syncContacts: sl(),
      repository: sl(),
      syncManager: sl(),
      networkInfo: sl(),
    ),
  );
}
