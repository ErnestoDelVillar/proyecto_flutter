import 'package:drift/drift.dart';

import '../../../../core/database/app_database.dart';
import '../dtos/pokemon_dto.dart';
import '../mappers/pokemon_mapper.dart';

/// Una fila de Pokémon junto con los nombres de sus tipos.
typedef PokemonWithTypeNames = (PokemonRow, List<String>);

class PokemonLocalDataSource {
  PokemonLocalDataSource(this._db);

  final AppDatabase _db;

  Future<SyncMetadataRow?> getSyncMetadata(String key) {
    return (_db.select(
      _db.syncMetadata,
    )..where((m) => m.resourceKey.equals(key))).getSingleOrNull();
  }

  Future<void> saveSyncState(
    String key, {
    required String status,
    int? nextOffset,
    DateTime? lastSuccessAt,
  }) {
    return _db
        .into(_db.syncMetadata)
        .insertOnConflictUpdate(
          SyncMetadataCompanion(
            resourceKey: Value(key),
            status: Value(status),
            nextOffset: nextOffset == null
                ? const Value.absent()
                : Value(nextOffset),
            lastSuccessAt: lastSuccessAt == null
                ? const Value.absent()
                : Value(lastSuccessAt),
          ),
        );
  }

  /// Guarda una página completa y su progreso en UNA transacción:
  /// o se guarda todo o no se guarda nada.
  /// Upsert por id remoto.
  Future<void> upsertCatalogPage({
    required String resourceKey,
    required List<PokemonDto> page,
    required int nextOffset,
  }) {
    final now = DateTime.now();
    final ids = page.map((d) => d.id).toList();
    final uniqueTypes = {
      for (final dto in page)
        for (final t in dto.types) t.id: t,
    };

    return _db.transaction(() async {
      // El orden importa por las claves foráneas: tipos, pokémon, relaciones.
      await _db.batch((b) {
        b.insertAllOnConflictUpdate(
          _db.types,
          uniqueTypes.values.map(PokemonMapper.toTypeCompanion).toList(),
        );
        b.insertAllOnConflictUpdate(
          _db.pokemons,
          page.map((d) => PokemonMapper.toPokemonCompanion(d, now)).toList(),
        );
        // Se reemplazan los tipos: si PokeAPI los cambió, prevalece el remoto.
        b.deleteWhere(_db.pokemonTypes, (t) => t.pokemonId.isIn(ids));
        b.insertAll(_db.pokemonTypes, [
          for (final d in page) ...PokemonMapper.toPokemonTypeCompanions(d),
        ]);
      });

      await saveSyncState(
        resourceKey,
        status: 'in_progress',
        nextOffset: nextOffset,
      );
    });
  }

  /// Catálogo observable: Pokémon unidos a sus tipos, ordenados por número.
  /// Drift vuelve a emitir cuando cambia cualquiera de las tres tablas.
  Stream<List<PokemonWithTypeNames>> watchCatalog() {
    final query =
        _db.select(_db.pokemons).join([
          leftOuterJoin(
            _db.pokemonTypes,
            _db.pokemonTypes.pokemonId.equalsExp(_db.pokemons.id),
          ),
          leftOuterJoin(
            _db.types,
            _db.types.id.equalsExp(_db.pokemonTypes.typeId),
          ),
        ])..orderBy([
          OrderingTerm.asc(_db.pokemons.nationalDexNumber),
          OrderingTerm.asc(_db.pokemonTypes.slot),
        ]);

    return query.watch().map((rows) {
      // El join devuelve una fila por cada tipo: se agrupan por Pokémon.
      final grouped = <int, PokemonWithTypeNames>{};
      for (final row in rows) {
        final pokemon = row.readTable(_db.pokemons);
        final type = row.readTableOrNull(_db.types);
        final entry = grouped.putIfAbsent(
          pokemon.id,
          () => (pokemon, <String>[]),
        );
        if (type != null) entry.$2.add(type.name);
      }
      return grouped.values.toList();
    });
  }

/// Observa los IDs marcados como favoritos en tiempo real (RF-FAV-04).
Stream<Set<int>> watchFavoriteIds() {
  return _db.select(_db.favorites).watch().map(
        (rows) => rows.map((row) => row.pokemonId).toSet(),
      );
}

Future<void> toggleFavorite(int pokemonId) async {
  await _db.transaction(() async {
    final existing = await (_db.select(_db.favorites)
          ..where((f) => f.pokemonId.equals(pokemonId)))
        .getSingleOrNull();

    if (existing != null) {
      await (_db.delete(_db.favorites)
            ..where((f) => f.pokemonId.equals(pokemonId)))
          .go();
    } else {
      await _db.into(_db.favorites).insertOnConflictUpdate(
            FavoritesCompanion(
              pokemonId: Value(pokemonId),
              createdAt: Value(DateTime.now().toUtc()),
            ),
          );
    }
  });
}
  /// URLs de sprite de todo el catálogo guardado, en orden de Pokédex.
  Future<List<String>> getSpriteUrls() {
    return (_db.select(_db.pokemons)
          ..orderBy([(p) => OrderingTerm.asc(p.nationalDexNumber)]))
        .map((row) => row.spriteUrl)
        .get();
  }
}
