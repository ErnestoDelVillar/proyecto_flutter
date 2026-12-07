import 'package:flutter/material.dart';

import '../../../../app/theme/pc_colors.dart';
import '../../domain/entities/pokemon.dart';
import '../utils/pokemon_formatters.dart';
import 'pokemon_sprite.dart';
import 'type_chip.dart';

/// Una fila del catálogo: sprite, número, nombre y tipos.
class PokemonListTile extends StatelessWidget {
  const PokemonListTile({
      super.key,
      required this.pokemon,
      required this.isFavorite,
      required this.onTap,
      required this.onToggleFavorite,});

  final Pokemon pokemon;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    // MergeSemantics hace que el lector de pantalla lea la fila como un
    // solo elemento: número, nombre y tipos (RNF-ACC-01).
    return MergeSemantics(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: PcColors.slot,
          border: Border.all(color: PcColors.blueLight),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            ExcludeSemantics(
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: PcColors.panel,
                  border: Border.all(color: PcColors.blue, width: 2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: PokemonSprite(url: pokemon.spriteUrl),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatDexNumber(pokemon.nationalDexNumber),
                    style: const TextStyle(color: PcColors.ink),
                  ),
                  Text(
                    formatPokemonName(pokemon.name),
                    style: const TextStyle(
                      color: PcColors.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      for (final type in pokemon.types) TypeChip(type: type),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
