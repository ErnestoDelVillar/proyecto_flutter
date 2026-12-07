import 'package:drift/drift.dart';

@TableIndex(name: 'idx_pokemon_abilities_pokemon', columns: {#pokemonId})
class PokemonAbilities extends Table {
  IntColumn get pokemonId => integer()();
  IntColumn get abilityId => integer()();
  IntColumn get slot => integer()();
  TextColumn get name => text()();
  TextColumn get effectSummary => text()();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {pokemonId, abilityId, slot};
}