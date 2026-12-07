import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:rxdart/rxdart.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../mappers/pokemon_detail_mapper.dart';

class PokemonDetailLocalDataSource {
  PokemonDetailLocalDataSource(this._db);

  final AppDatabase _db;

  /// Persiste todo el detalle en una transacción atómica (OF-02, OF-19, RNF-RES-04)
  /// sin tocar la tabla Favorites (OF-21).
  Future<void> upsertPokemonDetail(PokemonDetailBundle bundle) async {
    await _db.transaction(() async {
      // 1. Asegurar registro base en Pokemons (restaura datos si fueron alterados localmente)
      await _db.into(_db.pokemons).insertOnConflictUpdate(
            PokemonsCompanion.insert(
              id: Value(bundle.pokemonId),
              name: bundle.name,
              nationalDexNumber: bundle.nationalDexNumber,
              spriteUrl: Value(
                bundle.detailCompanion.officialArtworkUrl.value ??
                    bundle.detailCompanion.spriteUrl.value,
              ),
              updatedAt: DateTime.now().toUtc(),
            ),
          );

      // 2. Restaurar tipos asociados
      await (_db.delete(_db.pokemonTypes)
            ..where((t) => t.pokemonId.equals(bundle.pokemonId)))
          .go();
      for (final t in bundle.types) {
        await _db.into(_db.types).insertOnConflictUpdate(
              TypesCompanion.insert(
                id: Value(t.typeId),
                name: t.typeName,
              ),
            );
        await _db.into(_db.pokemonTypes).insertOnConflictUpdate(
              PokemonTypesCompanion.insert(
                pokemonId: bundle.pokemonId,
                typeId: t.typeId,
                slot: t.slot,
              ),
            );
      }

      // 3. Upsert detalle principal
      await _db
          .into(_db.pokemonDetails)
          .insertOnConflictUpdate(bundle.detailCompanion);

      // 4. Reemplazar habilidades sin duplicados (PS-06)
      await (_db.delete(_db.pokemonAbilities)
            ..where((t) => t.pokemonId.equals(bundle.pokemonId)))
          .go();
      if (bundle.abilities.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(_db.pokemonAbilities, bundle.abilities);
        });
      }

      // 5. Reemplazar movimientos sin duplicados
      await (_db.delete(_db.pokemonMoves)
            ..where((t) => t.pokemonId.equals(bundle.pokemonId)))
          .go();
      if (bundle.moves.isNotEmpty) {
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(_db.pokemonMoves, bundle.moves);
        });
      }

      // 6. Actualizar cadena evolutiva si fue consultada
      if (bundle.evolutionChainId != null && bundle.evolutions.isNotEmpty) {
        await (_db.delete(_db.pokemonEvolutions)
              ..where((t) => t.chainId.equals(bundle.evolutionChainId!)))
            .go();
        await _db.batch((batch) {
          batch.insertAllOnConflictUpdate(
            _db.pokemonEvolutions,
            bundle.evolutions,
          );
        });
      }
    });
  }

  /// Stream reactivo desde SQLite/Drift (OF-16).
  Stream<PokemonDetail?> watchPokemonDetail(int pokemonId) {
    final baseStream = (_db.select(_db.pokemons)
          ..where((p) => p.id.equals(pokemonId)))
        .watchSingleOrNull();

    final detailStream = (_db.select(_db.pokemonDetails)
          ..where((d) => d.pokemonId.equals(pokemonId)))
        .watchSingleOrNull();

    final typesStream = (_db.select(_db.pokemonTypes).join([
      innerJoin(_db.types, _db.types.id.equalsExp(_db.pokemonTypes.typeId)),
    ])
          ..where(_db.pokemonTypes.pokemonId.equals(pokemonId))
          ..orderBy([OrderingTerm.asc(_db.pokemonTypes.slot)]))
        .watch();

    final abilitiesStream = (_db.select(_db.pokemonAbilities)
          ..where((a) => a.pokemonId.equals(pokemonId))
          ..orderBy([OrderingTerm.asc(_db.pokemonAbilities.slot)]))
        .watch();

    final movesStream = (_db.select(_db.pokemonMoves)
          ..where((m) => m.pokemonId.equals(pokemonId)))
        .watch();

    final favStream = (_db.select(_db.favorites)
          ..where((f) => f.pokemonId.equals(pokemonId)))
        .watchSingleOrNull();

    final evolutionsStream = detailStream.switchMap((detail) {
      final chainId = detail?.evolutionChainId;
      if (chainId == null) {
        return Stream.value(const <PokemonEvolution>[]);
      }
      return (_db.select(_db.pokemonEvolutions)
            ..where((e) => e.chainId.equals(chainId))
            ..orderBy([OrderingTerm.asc(_db.pokemonEvolutions.sortOrder)]))
          .watch();
    });

    return Rx.combineLatest7(
      baseStream,
      detailStream,
      typesStream,
      abilitiesStream,
      movesStream,
      favStream,
      evolutionsStream,
      (base, detail, typeRows, abilityRows, moveRows, favRow, evoRows) {
        if (base == null && detail == null) return null;

        final typeNames = typeRows
            .map((r) => r.readTable(_db.types).name)
            .toList();

        final stats = _decodeStats(detail?.statsJson);
        final eggGroups = _decodeStringList(detail?.eggGroupsJson);
        final varieties = _decodeVarieties(detail?.varietiesJson);
        final versionGroups = _decodeStringList(detail?.versionGroupsJson);

        final abilities = abilityRows
            .map(
              (a) => PokemonAbilityInfo(
                abilityId: a.abilityId,
                name: a.name,
                effectSummary: a.effectSummary,
                isHidden: a.isHidden,
                slot: a.slot,
              ),
            )
            .toList();

        final moves = moveRows
            .map(
              (m) => PokemonMoveEntry(
                moveId: m.moveId,
                name: m.name,
                versionGroup: m.versionGroup,
                learnMethod: m.learnMethod,
                levelLearned: m.levelLearned,
                typeName: m.typeName,
                damageClass: m.damageClass,
                power: m.power,
                accuracy: m.accuracy,
                pp: m.pp,
              ),
            )
            .toList();

        final evoFamily = detail?.evolutionChainId != null
            ? _buildEvolutionTree(detail!.evolutionChainId!, evoRows)
            : null;

        final genId = detail?.generationId ?? 1;

        return PokemonDetail(
          pokemonId: pokemonId,
          speciesId: detail?.speciesId ?? (base?.nationalDexNumber ?? pokemonId),
          nationalDexNumber: base?.nationalDexNumber ?? (detail?.speciesId ?? pokemonId),
          name: base?.name ?? 'pokemon-$pokemonId',
          types: typeNames,
          isFavorite: favRow != null,
          hasFullDetail: detail != null,
          officialArtworkUrl: detail?.officialArtworkUrl ?? base?.spriteUrl,
          officialArtworkShinyUrl: detail?.officialArtworkShinyUrl,
          spriteUrl: detail?.spriteUrl ?? base?.spriteUrl,
          spriteShinyUrl: detail?.spriteShinyUrl,
          heightMeters: (detail?.height ?? 0) / 10.0,
          weightKg: (detail?.weight ?? 0) / 10.0,
          eggGroups: eggGroups,
          stats: stats,
          abilities: abilities,
          evolutionFamily: evoFamily,
          moves: moves,
          availableVersionGroups: versionGroups,
          varieties: varieties,
          regionGameInfo: PokemonRegionGameInfo(
            generationId: genId,
            regionName: _regionNameForGeneration(genId),
            versionGroups: versionGroups,
          ),
          updatedAt: detail?.updatedAt ?? base?.updatedAt,
        );
      },
    );
  }

  EvolutionFamily _buildEvolutionTree(
    int chainId,
    List<PokemonEvolution> rows,
  ) {
    if (rows.isEmpty) {
      return EvolutionFamily(
        chainId: chainId,
        roots: const [],
        totalSpeciesCount: 0,
      );
    }

    final byParent = <int?, List<PokemonEvolution>>{};
    final validSpeciesIds = rows.map((r) => r.speciesId).toSet();

    for (final row in rows) {
      final parentKey = (row.evolvesFromSpeciesId != null &&
              validSpeciesIds.contains(row.evolvesFromSpeciesId))
          ? row.evolvesFromSpeciesId
          : null;
      byParent.putIfAbsent(parentKey, () => []).add(row);
    }

    EvolutionNode buildNode(PokemonEvolution current) {
      final childrenRows = byParent[current.speciesId] ?? const [];
      return EvolutionNode(
        speciesId: current.speciesId,
        defaultPokemonId: current.defaultPokemonId,
        speciesName: current.speciesName,
        evolvesFromSpeciesId: current.evolvesFromSpeciesId,
        artworkUrl: current.artworkUrl,
        triggerType: current.triggerType,
        triggerDescription: current.triggerDescription,
        children: childrenRows.map(buildNode).toList(),
      );
    }

    final rootRows = byParent[null] ?? [rows.first];
    return EvolutionFamily(
      chainId: chainId,
      roots: rootRows.map(buildNode).toList(),
      totalSpeciesCount: rows.length,
    );
  }

  List<String> _decodeStringList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return (jsonDecode(raw) as List).map((e) => e.toString()).toList();
  }

  List<PokemonStat> _decodeStats(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return (jsonDecode(raw) as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return PokemonStat(
        key: m['key'] as String,
        label: m['label'] as String,
        baseStat: m['baseStat'] as int,
      );
    }).toList();
  }

  List<PokemonVariety> _decodeVarieties(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    return (jsonDecode(raw) as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return PokemonVariety(
        pokemonId: m['pokemonId'] as int,
        name: m['name'] as String,
        formLabel: m['formLabel'] as String,
        isDefault: m['isDefault'] as bool,
        types: (m['types'] as List).map((t) => t.toString()).toList(),
        officialArtworkUrl: m['officialArtworkUrl'] as String?,
        spriteUrl: m['spriteUrl'] as String?,
      );
    }).toList();
  }

  String _regionNameForGeneration(int gen) {
    switch (gen) {
      case 1:
        return 'Kanto (Generación I)';
      case 2:
        return 'Johto (Generación II)';
      case 3:
        return 'Hoenn (Generación III)';
      case 4:
        return 'Sinnoh (Generación IV)';
      case 5:
        return 'Teselia / Unova (Generación V)';
      case 6:
        return 'Kalos (Generación VI)';
      case 7:
        return 'Alola (Generación VII)';
      case 8:
        return 'Galar / Hisui (Generación VIII)';
      case 9:
        return 'Paldea (Generación IX)';
      default:
        return 'Región Desconocida';
    }
  }
}