import 'package:drift/drift.dart';

@TableIndex(
  name: 'idx_pokemon_moves_lookup',
  columns: {#pokemonId, #versionGroup, #learnMethod},
)
class PokemonMoves extends Table {
  IntColumn get pokemonId => integer()();
  IntColumn get moveId => integer()();
  TextColumn get versionGroup => text()();
  TextColumn get learnMethod => text()();
  IntColumn get levelLearned => integer().withDefault(const Constant(0))();
  TextColumn get name => text()();
  TextColumn get typeName => text()();
  TextColumn get damageClass => text().withDefault(const Constant('status'))();
  IntColumn get power => integer().nullable()();
  IntColumn get accuracy => integer().nullable()();
  IntColumn get pp => integer().nullable()();

  @override
  Set<Column> get primaryKey => {
        pokemonId,
        moveId,
        versionGroup,
        learnMethod,
        levelLearned,
      };
}