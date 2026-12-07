import 'package:graphql/client.dart';

class PokemonDetailRemoteDataSource {
  PokemonDetailRemoteDataSource(this._client);

  final GraphQLClient _client;

  static const String _detailQuery = r'''
    query GetPokemonDetail($id: Int!,$includeChain: Boolean!) {
      pokemon_v2_pokemon_by_pk(id: $id) {
        id
        name
        height
        weight
        pokemon_species_id
        pokemon_v2_pokemontypes(order_by: {slot: asc}) {
          slot
          pokemon_v2_type {
            id
            name
          }
        }
        pokemon_v2_pokemonsprites {
          officialArtwork: sprites(path: "other.official-artwork.front_default")
          officialArtworkShiny: sprites(path: "other.official-artwork.front_shiny")
          frontDefault: sprites(path: "front_default")
          frontShiny: sprites(path: "front_shiny")
        }
        pokemon_v2_pokemonstats(order_by: {stat_id: asc}) {
          base_stat
          pokemon_v2_stat {
            id
            name
          }
        }
        pokemon_v2_pokemonabilities(order_by: {slot: asc}) {
          slot
          is_hidden
          pokemon_v2_ability {
            id
            name
            pokemon_v2_abilityeffecttexts(where: {language_id: {_in: [7, 9]}}) {
              short_effect
              effect
              language_id
            }
            pokemon_v2_abilityflavortexts(
              where: {language_id: {_in: [7, 9]}}
              limit: 4
            ) {
              flavor_text
              language_id
            }
          }
        }
        pokemon_v2_pokemonmoves {
          level
          pokemon_v2_move {
            id
            name
            power
            accuracy
            pp
            pokemon_v2_type {
              name
            }
            pokemon_v2_movedamageclass {
              name
            }
          }
          pokemon_v2_movelearnmethod {
            name
          }
          pokemon_v2_versiongroup {
            id
            name
          }
        }
        pokemon_v2_pokemonspecy {
          id
          name
          generation_id
          evolution_chain_id
          pokemon_v2_pokemonegggroups {
            pokemon_v2_egggroup {
              name
            }
          }
          varieties: pokemon_v2_pokemons(order_by: {id: asc}) {
            id
            name
            is_default
            pokemon_v2_pokemontypes(order_by: {slot: asc}) {
              slot
              pokemon_v2_type {
                name
              }
            }
            pokemon_v2_pokemonsprites {
              officialArtwork: sprites(path: "other.official-artwork.front_default")
              frontDefault: sprites(path: "front_default")
            }
            pokemon_v2_pokemonforms {
              form_name
            }
          }
          pokemon_v2_evolutionchain @include(if: $includeChain) {
            id
            pokemon_v2_pokemonspecies(order_by: {id: asc}) {
              id
              name
              evolves_from_species_id
              pokemon_v2_pokemons(where: {is_default: {_eq: true}}, limit: 1) {
                id
                pokemon_v2_pokemonsprites {
                  officialArtwork: sprites(path: "other.official-artwork.front_default")
                  frontDefault: sprites(path: "front_default")
                }
              }
              pokemon_v2_pokemonevolutions {
                min_level
                min_happiness
                min_beauty
                min_affection
                time_of_day
                needs_overworld_rain
                turn_upside_down
                pokemon_v2_evolutiontrigger {
                  name
                }
                pokemon_v2_item {
                  name
                }
                heldItem: pokemonV2ItemByHeldItemId {
                  name
                }
                knownMove: pokemon_v2_move {
                  name
                }
                location: pokemon_v2_location {
                  name
                }
              }
            }
          }
        }
      }
    }
  ''';

  Future> fetchPokemonDetailRaw(
    int pokemonId, {
    required bool includeChain,
  }) async {
    final result = await _client
        .query(
          QueryOptions(
            document: gql(_detailQuery),
            variables: {
              'id': pokemonId,
              'includeChain': includeChain,
            },
            fetchPolicy: FetchPolicy.networkOnly,
          ),
        )
        .timeout(const Duration(seconds: 12));

    if (result.hasException) {
      throw result.exception!;
    }

    final data = result.data?['pokemon_v2_pokemon_by_pk'];
    if (data == null) {
      throw StateError('Pokémon #$pokemonId no encontrado en PokeAPI');
    }
    return Map<String, dynamic>.from(data as Map);
  }
}