import 'package:drift/drift.dart';

@TableIndex(name: 'idx_pokemon_evolutions_chain', columns: {#chainId})
class PokemonEvolutions extends Table {
  IntColumn get chainId => integer()();
  IntColumn get speciesId => integer()();
  IntColumn get defaultPokemonId => integer()();
  TextColumn get speciesName => text()();
  IntColumn get evolvesFromSpeciesId => integer().nullable()();
  TextColumn get artworkUrl => text().nullable()();
  TextColumn get triggerType => text().nullable()();
  TextColumn get triggerDescription => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {chainId, speciesId};
}