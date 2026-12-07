import '../entities/pokemon.dart';
import '../entities/pokemon_detail.dart';

abstract class PokemonRepository {
  /// Sincronización remoto → local: descarga el catálogo de PokeAPI
  /// y lo guarda en la base local. Si falla, los datos locales válidos se conservan.
  Future<void> syncCatalogFromRemote();
  Future<void> syncNextPage();
  Future<void> refreshCatalog();

  /// Catálogo observable desde la base local, ordenado por número de Pokédex.
  /// Emite una lista nueva cada vez que cambian los datos guardados.
  Stream<List<Pokemon>> watchCatalog({String query = ''});

  Stream<PokemonDetail?> watchPokemonDetail(int pokemonId);
  Future<void> syncPokemonDetail(
    int pokemonId, {
    bool skipEvolutionChain = false,
  });
  Stream<Set<int>> watchFavoriteIds();
  Future<void> toggleFavorite(int pokemonId);
}

  Stream<PokemonDetail?> watchPokemonDetail(int pokemonId);
  Future<void> syncPokemonDetail(
    int pokemonId, {
    bool skipEvolutionChain = false,
  });



}
