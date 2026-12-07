import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:graphql/client.dart';

import '../../core/database/app_database.dart';
import '../../core/network/graphql_client_factory.dart';
import '../../features/pokemon/data/datasources/pokemon_local_datasource.dart';
import '../../features/pokemon/data/datasources/pokemon_remote_datasource.dart';
import '../../features/pokemon/data/datasources/pokemon_detail_local_datasource.dart';
import '../../features/pokemon/data/datasources/pokemon_detail_remote_datasource.dart';
import '../../features/pokemon/data/repositories/pokemon_repository_impl.dart';
import '../../features/pokemon/domain/repositories/pokemon_repository.dart';

import '../../core/network/sprite_cache.dart';

/// Raíz de composición: único lugar que une data con el resto de la app.
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final graphQLClientProvider = Provider<GraphQLClient>((ref) {
  return GraphQLClientFactory.create();
});

final pokemonLocalDataSourceProvider = Provider<PokemonLocalDataSource>((ref) {
  return PokemonLocalDataSource(ref.watch(appDatabaseProvider));
});

final pokemonRemoteDataSourceProvider = Provider<PokemonRemoteDataSource>((ref) {
  return PokemonRemoteDataSource(ref.watch(graphQLClientProvider));
});

final pokemonDetailLocalDataSourceProvider =
    Provider<PokemonDetailLocalDataSource>((ref) {
  return PokemonDetailLocalDataSource(ref.watch(appDatabaseProvider));
});

final pokemonDetailRemoteDataSourceProvider =
    Provider<PokemonDetailRemoteDataSource>((ref) {
  return PokemonDetailRemoteDataSource(ref.watch(graphQLClientProvider));
});

final pokemonRepositoryProvider = Provider<PokemonRepository>((ref) {
  return PokemonRepositoryImpl(
    localDataSource: ref.watch(pokemonLocalDataSourceProvider),
    remoteDataSource: ref.watch(pokemonRemoteDataSourceProvider),
    detailLocalDataSource: ref.watch(pokemonDetailLocalDataSourceProvider),
    detailRemoteDataSource: ref.watch(pokemonDetailRemoteDataSourceProvider),
  );
});

final favoriteIdsStreamProvider = StreamProvider<Set<int>>((ref) {
  return ref.watch(pokemonRepositoryProvider).watchFavoriteIds();
});
final graphQLClientProvider = Provider<GraphQLClient>(
  (ref) => createGraphQLClient(),
);

final pokemonRepositoryProvider = Provider<PokemonRepository>((ref) {
  return PokemonRepositoryImpl(
    remote: PokemonRemoteDataSource(ref.watch(graphQLClientProvider)),
    local: PokemonLocalDataSource(ref.watch(appDatabaseProvider)),
    spriteCache: spriteCache,
  );
});
