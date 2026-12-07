import 'package:drift/drift.dart';

class PokemonDetails extends Table {
  IntColumn get pokemonId => integer()();
  IntColumn get speciesId => integer()();
  IntColumn get evolutionChainId => integer().nullable()();
  IntColumn get generationId => integer().withDefault(const Constant(1))();
  IntColumn get height => integer().withDefault(const Constant(0))(); // decímetros
  IntColumn get weight => integer().withDefault(const Constant(0))(); // hectogramos
  TextColumn get officialArtworkUrl => text().nullable()();
  TextColumn get officialArtworkShinyUrl => text().nullable()();
  TextColumn get spriteUrl => text().nullable()();
  TextColumn get spriteShinyUrl => text().nullable()();
  TextColumn get eggGroupsJson => text().withDefault(const Constant('[]'))();
  TextColumn get statsJson => text().withDefault(const Constant('[]'))();
  TextColumn get varietiesJson => text().withDefault(const Constant('[]'))();
  TextColumn get versionGroupsJson => text().withDefault(const Constant('[]'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {pokemonId};
}