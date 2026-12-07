import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../utils/pokemon_formatters.dart';

class EvolutionTreeSection extends StatelessWidget {
  const EvolutionTreeSection({
    super.key,
    required this.family,
    required this.currentSpeciesId,
    required this.onSelectNode,
  });

  final EvolutionFamily? family;
  final int currentSpeciesId;
  final ValueChanged<EvolutionNode> onSelectNode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Evoluciones',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            if (family == null || family!.doesNotEvolve)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.block, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'No evoluciona',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: family!.roots
                      .map((root) => _buildBranch(context, root))
                      .toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBranch(BuildContext context, EvolutionNode node) {
    final isCurrent = node.speciesId == currentSpeciesId;
    final theme = Theme.of(context);

    final nodeTile = Semantics(
      button: !isCurrent,
      selected: isCurrent,
      label: 'Evolución ${formatPokemonName(node.speciesName)}'
          '${node.triggerDescription != null ? ', requisito ${node.triggerDescription}' : ''}',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: isCurrent ? null : () => onSelectNode(node),
        child: Container(
          constraints: const BoxConstraints(minWidth: 108, minHeight: 112),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: isCurrent
                ? theme.colorScheme.primaryContainer
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isCurrent
                  ? theme.colorScheme.primary
                  : theme.colorScheme.outlineVariant,
              width: isCurrent ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 56,
                height: 56,
                child: node.artworkUrl != null
                    ? CachedNetworkImage(
                        imageUrl: node.artworkUrl!,
                        fit: BoxFit.contain,
                        errorWidget: (_, __, ___) =>
                            const Icon(Icons.catching_pokemon, size: 32),
                      )
                    : const Icon(Icons.catching_pokemon, size: 32),
              ),
              const SizedBox(height: 6),
              Text(
                formatPokemonName(node.speciesName),
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                ),
              ),
              Text(
                formatDexNumber(node.speciesId),
                style: theme.textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ),
    );

    if (node.children.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: nodeTile,
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        nodeTile,
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: node.children.map((child) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Column(
                      children: [
                        const Icon(Icons.arrow_forward, size: 18),
                        if (child.triggerDescription != null)
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              child.triggerDescription!,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  _buildBranch(context, child),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}