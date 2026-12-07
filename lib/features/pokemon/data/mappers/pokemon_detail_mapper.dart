import 'dart:convert';
import 'package:drift/drift.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/pokemon_detail.dart';

class PokemonDetailBundle {
  const PokemonDetailBundle({
    required this.pokemonId,
    required this.name,
    required this.nationalDexNumber,
    required this.types,
    required this.detailCompanion,
    required this.abilities,
    required this.moves,
    this.evolutionChainId,
    this.evolutions = const [],
  });

  final int pokemonId;
  final String name;
  final int nationalDexNumber;
  final List<({int typeId, String typeName, int slot})> types;
  final PokemonDetailsCompanion detailCompanion;
  final List<PokemonAbilitiesCompanion> abilities;
  final List<PokemonMovesCompanion> moves;
  final int? evolutionChainId;
  final List<PokemonEvolutionsCompanion> evolutions;
}

class PokemonDetailMapper {
  static PokemonDetailBundle fromGraphQl(Map<String, dynamic> raw) {
    final pokemonId = raw['id'] as int;
    final name = raw['name'] as String;
    final height = (raw['height'] as int?) ?? 0;
    final weight = (raw['weight'] as int?) ?? 0;
    final species = Map<String, dynamic>.from(
      (raw['pokemon_v2_pokemonspecy'] as Map?) ?? const {},
    );
    final speciesId = (species['id'] as int?) ??
        (raw['pokemon_species_id'] as int?) ??
        pokemonId;
    final generationId = (species['generation_id'] as int?) ?? 1;
    final evolutionChainId = species['evolution_chain_id'] as int?;

    // Tipos (1-2)
    final rawTypes = (raw['pokemon_v2_pokemontypes'] as List?) ?? const [];
    final types = rawTypes.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final typeObj = Map<String, dynamic>.from(m['pokemon_v2_type'] as Map);
      return (
        typeId: typeObj['id'] as int,
        typeName: typeObj['name'] as String,
        slot: m['slot'] as int,
      );
    }).toList();

    // Sprites y artwork oficial
    final spritesList = (raw['pokemon_v2_pokemonsprites'] as List?) ?? const [];
    final spriteMap = spritesList.isNotEmpty
        ? Map<String, dynamic>.from(spritesList.first as Map)
        : const <String, dynamic>{};
    final officialArtwork = spriteMap['officialArtwork'] as String?;
    final officialArtworkShiny = spriteMap['officialArtworkShiny'] as String?;
    final frontDefault = spriteMap['frontDefault'] as String?;
    final frontShiny = spriteMap['frontShiny'] as String?;

    // Egg Groups
    final rawEggGroups =
        (species['pokemon_v2_pokemonegggroups'] as List?) ?? const [];
    final eggGroups = rawEggGroups
        .map((e) => ((e as Map)['pokemon_v2_egggroup'] as Map)['name'] as String)
        .toList();

    // Estadísticas base
    final rawStats = (raw['pokemon_v2_pokemonstats'] as List?) ?? const [];
    final statsList = rawStats.map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      final statName = (m['pokemon_v2_stat'] as Map)['name'] as String;
      return {
        'key': statName,
        'label': _shortStatLabel(statName),
        'baseStat': (m['base_stat'] as int?) ?? 0,
      };
    }).toList();

    // Variantes y formas
    final rawVarieties = (species['varieties'] as List?) ?? const [];
    final varietiesList = rawVarieties.map((v) {
      final vm = Map<String, dynamic>.from(v as Map);
      final vId = vm['id'] as int;
      final vName = vm['name'] as String;
      final isDefault = (vm['is_default'] as bool?) ?? false;
      final vTypes = ((vm['pokemon_v2_pokemontypes'] as List?) ?? const [])
          .map((t) => ((t as Map)['pokemon_v2_type'] as Map)['name'] as String)
          .toList();
      final vSpritesList =
          (vm['pokemon_v2_pokemonsprites'] as List?) ?? const [];
      final vSprite = vSpritesList.isNotEmpty
          ? Map<String, dynamic>.from(vSpritesList.first as Map)
          : const <String, dynamic>{};
      final forms = (vm['pokemon_v2_pokemonforms'] as List?) ?? const [];
      final formName = forms.isNotEmpty
          ? ((forms.first as Map)['form_name'] as String?) ?? ''
          : '';
      return {
        'pokemonId': vId,
        'name': vName,
        'formLabel': _formatFormLabel(vName, formName, isDefault),
        'isDefault': isDefault,
        'types': vTypes,
        'officialArtworkUrl': vSprite['officialArtwork'],
        'spriteUrl': vSprite['frontDefault'],
      };
    }).toList();

    // Habilidades (RF-DET-03: efecto resumido 140-160 caracteres)
    final rawAbilities =
        (raw['pokemon_v2_pokemonabilities'] as List?) ?? const [];
    final abilities = rawAbilities.map((a) {
      final am = Map<String, dynamic>.from(a as Map);
      final abObj = Map<String, dynamic>.from(am['pokemon_v2_ability'] as Map);
      final effectTexts =
          (abObj['pokemon_v2_abilityeffecttexts'] as List?) ?? const [];
      final flavorTexts =
          (abObj['pokemon_v2_abilityflavortexts'] as List?) ?? const [];

      final pickedText = _pickLocalizedAbilityText(effectTexts, flavorTexts);
      final summary = PokemonAbilityInfo.summarizeEffect(pickedText);

      return PokemonAbilitiesCompanion.insert(
        pokemonId: pokemonId,
        abilityId: abObj['id'] as int,
        slot: am['slot'] as int,
        name: abObj['name'] as String,
        effectSummary: summary,
        isHidden: Value((am['is_hidden'] as bool?) ?? false),
      );
    }).toList();

    // Movimientos (RF-DET-05)
    final rawMoves = (raw['pokemon_v2_pokemonmoves'] as List?) ?? const [];
    final versionGroupSet = <String>{};
    final moveMap = <String, PokemonMovesCompanion>{};

    for (final m in rawMoves) {
      final mm = Map<String, dynamic>.from(m as Map);
      final moveObj = Map<String, dynamic>.from(mm['pokemon_v2_move'] as Map);
      final moveId = moveObj['id'] as int;
      final vgName = (mm['pokemon_v2_versiongroup'] as Map)['name'] as String;
      final method = (mm['pokemon_v2_movelearnmethod'] as Map)['name'] as String;
      final level = (mm['level'] as int?) ?? 0;

      versionGroupSet.add(vgName);
      final dedupKey = '$moveId|$vgName|$method|$level';

      moveMap[dedupKey] = PokemonMovesCompanion.insert(
        pokemonId: pokemonId,
        moveId: moveId,
        versionGroup: vgName,
        learnMethod: method,
        levelLearned: Value(level),
        name: moveObj['name'] as String,
        typeName: (moveObj['pokemon_v2_type'] as Map)['name'] as String,
        damageClass: Value(
          ((moveObj['pokemon_v2_movedamageclass'] as Map?)?['name'] as String?) ??
              'status',
        ),
        power: Value(moveObj['power'] as int?),
        accuracy: Value(moveObj['accuracy'] as int?),
        pp: Value(moveObj['pp'] as int?),
      );
    }

    // Cadena evolutiva (RF-DET-04)
    final evolutions = <PokemonEvolutionsCompanion>[];
    final chainData = species['pokemon_v2_evolutionchain'];
    if (chainData is Map && evolutionChainId != null) {
      final chainSpecies =
          (chainData['pokemon_v2_pokemonspecies'] as List?) ?? const [];
      for (var i = 0; i < chainSpecies.length; i++) {
        final sp = Map<String, dynamic>.from(chainSpecies[i] as Map);
        final spId = sp['id'] as int;
        final spName = sp['name'] as String;
        final fromId = sp['evolves_from_species_id'] as int?;
        final defaultPokes = (sp['pokemon_v2_pokemons'] as List?) ?? const [];
        var defaultPokeId = spId;
        String? spArtwork;
        if (defaultPokes.isNotEmpty) {
          final dp = Map<String, dynamic>.from(defaultPokes.first as Map);
          defaultPokeId = dp['id'] as int;
          final dpSprites =
              (dp['pokemon_v2_pokemonsprites'] as List?) ?? const [];
          if (dpSprites.isNotEmpty) {
            final sm = Map<String, dynamic>.from(dpSprites.first as Map);
            spArtwork = (sm['officialArtwork'] as String?) ??
                (sm['frontDefault'] as String?);
          }
        }

        final evoList = (sp['pokemon_v2_pokemonevolutions'] as List?) ?? const [];
        final parsedTrigger = _parseEvolutionTrigger(evoList);

        evolutions.add(
          PokemonEvolutionsCompanion.insert(
            chainId: evolutionChainId,
            speciesId: spId,
            defaultPokemonId: defaultPokeId,
            speciesName: spName,
            evolvesFromSpeciesId: Value(fromId),
            artworkUrl: Value(spArtwork),
            triggerType: Value(parsedTrigger.type),
            triggerDescription: Value(parsedTrigger.description),
            sortOrder: Value(i),
          ),
        );
      }
    }

    final detailCompanion = PokemonDetailsCompanion.insert(
      pokemonId: pokemonId,
      speciesId: speciesId,
      evolutionChainId: Value(evolutionChainId),
      generationId: Value(generationId),
      height: Value(height),
      weight: Value(weight),
      officialArtworkUrl: Value(officialArtwork),
      officialArtworkShinyUrl: Value(officialArtworkShiny),
      spriteUrl: Value(frontDefault),
      spriteShinyUrl: Value(frontShiny),
      eggGroupsJson: Value(jsonEncode(eggGroups)),
      statsJson: Value(jsonEncode(statsList)),
      varietiesJson: Value(jsonEncode(varietiesList)),
      versionGroupsJson: Value(jsonEncode(versionGroupSet.toList())),
      updatedAt: DateTime.now().toUtc(),
    );

    return PokemonDetailBundle(
      pokemonId: pokemonId,
      name: name,
      nationalDexNumber: speciesId,
      types: types,
      detailCompanion: detailCompanion,
      abilities: abilities,
      moves: moveMap.values.toList(),
      evolutionChainId: evolutionChainId,
      evolutions: evolutions,
    );
  }

  static String _shortStatLabel(String key) {
    switch (key) {
      case 'hp':
        return 'HP';
      case 'attack':
        return 'Atk';
      case 'defense':
        return 'Def';
      case 'special-attack':
        return 'SpA';
      case 'special-defense':
        return 'SpD';
      case 'speed':
        return 'Spe';
      default:
        return key.toUpperCase();
    }
  }

  static String _formatFormLabel(String name, String formName, bool isDefault) {
    if (isDefault) return 'Forma Base';
    if (formName.isNotEmpty) {
      return formName
          .split('-')
          .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
          .join(' ');
    }
    return name
        .split('-')
        .skip(1)
        .map((w) => w.isEmpty ? w : '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String _pickLocalizedAbilityText(
    List<dynamic> effectTexts,
    List<dynamic> flavorTexts,
  ) {
    for (final lang in [7, 9]) {
      for (final e in effectTexts) {
        final m = e as Map;
        if (m['language_id'] == lang) {
          final shortEff = (m['short_effect'] as String?)?.trim() ?? '';
          if (shortEff.isNotEmpty) return shortEff;
          final fullEff = (m['effect'] as String?)?.trim() ?? '';
          if (fullEff.isNotEmpty) return fullEff;
        }
      }
      for (final f in flavorTexts) {
        final m = f as Map;
        if (m['language_id'] == lang) {
          final flavor = (m['flavor_text'] as String?)?.trim() ?? '';
          if (flavor.isNotEmpty) return flavor;
        }
      }
    }
    return '';
  }

  static ({String? type, String? description}) _parseEvolutionTrigger(
    List<dynamic> evoList,
  ) {
    if (evoList.isEmpty) return (type: null, description: null);
    final e = Map<String, dynamic>.from(evoList.first as Map);
    final triggerName =
        ((e['pokemon_v2_evolutiontrigger'] as Map?)?['name'] as String?) ??
            'level-up';
    final minLevel = e['min_level'] as int?;
    final minHappiness = e['min_happiness'] as int?;
    final minAffection = e['min_affection'] as int?;
    final timeOfDay = (e['time_of_day'] as String?) ?? '';
    final item = (e['pokemon_v2_item'] as Map?)?['name'] as String?;
    final heldItem = (e['heldItem'] as Map?)?['name'] as String?;
    final knownMove = (e['knownMove'] as Map?)?['name'] as String?;

    final timeSuffix = timeOfDay == 'day'
        ? ' (Día)'
        : timeOfDay == 'night'
            ? ' (Noche)'
            : '';

    if (triggerName == 'trade') {
      if (heldItem != null) {
        return (
          type: 'Intercambio',
          description: 'Intercambio (${_prettySlug(heldItem)})',
        );
      }
      return (type: 'Intercambio', description: 'Intercambio');
    }

    if (triggerName == 'use-item' && item != null) {
      return (type: 'Objeto', description: _prettySlug(item));
    }

    if (minHappiness != null || minAffection != null) {
      return (type: 'Amistad', description: 'Amistad$timeSuffix');
    }

    if (minLevel != null) {
      return (type: 'Nivel', description: 'Nv. $minLevel$timeSuffix');
    }

    if (knownMove != null) {
      return (
        type: 'Movimiento',
        description: 'Conocer ${_prettySlug(knownMove)}',
      );
    }

    if (timeOfDay.isNotEmpty) {
      return (type: 'Hora', description: 'Subir nivel$timeSuffix');
    }

    return (type: 'Especial', description: _prettySlug(triggerName));
  }

  static String _prettySlug(String slug) => slug
      .split('-')
      .map((s) => s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}')
      .join(' ');
}