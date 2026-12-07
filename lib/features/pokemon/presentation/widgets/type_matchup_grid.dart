import 'package:flutter/material.dart';
import '../../domain/entities/pokemon_detail.dart';
import 'type_chip.dart';

class TypeMatchupSection extends StatelessWidget {
  const TypeMatchupSection({super.key, required this.matchups});

  final TypeMatchupSummary matchups;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = <({String label, String badge, List<String> types})>[
      (label: 'Súper débil', badge: '×4', types: matchups.quadrupleWeak),
      (label: 'Débil', badge: '×2', types: matchups.doubleWeak),
      (label: 'Resistente', badge: '×0.5', types: matchups.halfResistant),
      (label: 'Muy resistente', badge: '×0.25', types: matchups.quarterResistant),
      (label: 'Inmune', badge: '×0', types: matchups.immune),
    ].where((g) => g.types.isNotEmpty).toList();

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
              'Matchups de Daño por Tipo',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ...groups.map((group) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            group.badge,
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          group.label,
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: group.types
                          .map((t) => TypeChip(typeName: t))
                          .toList(),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}