import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/pc_colors.dart';
import '../../../../core/errors/failures.dart';
import '../providers/catalog_providers.dart';
import '../widgets/pokemon_list_tile.dart';
import '../widgets/state_message.dart';
import '../widgets/sync_status_strip.dart';

class PokemonListPage extends ConsumerWidget {
  const PokemonListPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // La pantalla lee SOLO de la base local (catalogProvider).
    final catalog = ref.watch(catalogProvider);
    // Mirar este provider lanza la sync en segundo plano la primera vez.
    final sync = ref.watch(catalogSyncProvider);
    final favoriteIds = ref.watch(favoriteIdsStreamProvider).valueOrNull ?? const <int>{};
    final syncing = sync.isLoading;
    final failure = sync.value;

    void retrySync() => ref.invalidate(catalogSyncProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'POKÉDEX',
          style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 2),
        ),
        centerTitle: true,
        backgroundColor: PcColors.blue,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        top: false,
        child: catalog.when(
          loading: () => const StateMessage(
            icon: Icons.list_alt,
            title: 'Cargando catálogo…',
            showProgress: true,
          ),
          error: (error, stackTrace) => StateMessage(
            icon: Icons.error_outline,
            title: 'No se pudieron leer los datos guardados',
            actionLabel: 'Reintentar',
            onAction: () => ref.invalidate(catalogProvider),
          ),
          data: (pokemons) {
            if (pokemons.isEmpty) {
              return _buildEmpty(syncing, failure, retrySync);
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: SyncStatusStrip(
                    syncing: syncing,
                    failure: failure,
                    onRetry: retrySync,
                  ),
                ),
                Expanded(
                  // builder = construcción diferida: solo se crean las
                  // filas visibles (RNF-REN-01).
                  child: ListView.builder(
                    itemCount: pokemons.length,
                    itemBuilder: (context, index) {
                      final pokemon = pokemons[index];
                      return PokemonListTile(
                        key: ValueKey(pokemon.id),
                        pokemon: pokemon,
                        isFavorite: favoriteIds.contains(pokemon.id),
                          onToggleFavorite: () =>
                              ref.read(pokemonRepositoryProvider).toggleFavorite(pokemon.id),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PokemonDetailPage(pokemonId: pokemon.id),
                              ),
                            );
                          },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildEmpty(bool syncing, Failure? failure, VoidCallback retry) {
    if (syncing) {
      return const StateMessage(
        icon: Icons.downloading,
        title: 'Descargando Pokémon…',
        message:
            'La primera vez puede tardar un poco. Puedes seguir usando la app.',
        showProgress: true,
      );
    }
    if (failure != null) {
      return StateMessage(
        icon: Icons.cloud_off,
        title: 'Aún no hay Pokémon guardados',
        message:
            '${failure.message} Conéctate a internet para descargar el catálogo.',
        actionLabel: 'Reintentar',
        onAction: retry,
      );
    }
    return StateMessage(
      icon: Icons.inventory_2_outlined,
      title: 'No hay Pokémon guardados',
      actionLabel: 'Reintentar',
      onAction: retry,
    );
  }
}
