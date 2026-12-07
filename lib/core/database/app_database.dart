import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables/favorites.dart';
import 'tables/pokemon_types.dart';
import 'tables/pokemons.dart';
import 'tables/sync_metadata.dart';
import 'tables/types.dart';

part 'app_database.g.dart';

@DriftDatabase(tables: [Pokemons, Types, PokemonTypes, Favorites, SyncMetadata])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor]) : super(executor ?? _openConnection());

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (Migrator m, int from, int to) async {
            if (from < 2) {
              await m.createTable(pokemonDetails);
              await m.createTable(pokemonAbilities);
              await m.createTable(pokemonMoves);
              await m.createTable(pokemonEvolutions);
            }
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

QueryExecutor _openConnection() {
  return LazyDatabase(() async {
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'pokedex.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
