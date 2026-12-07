class PokemonStat {
  const PokemonStat({
    required this.key,
    required this.label,
    required this.baseStat,
  });

  final String key; // hp, attack, defense, special-attack, special-defense, speed
  final String label; // HP, Atk, Def, SpA, SpD, Spe
  final int baseStat;

  double get percentage => (baseStat / 255.0).clamp(0.0, 1.0);
  int get percentageInt => (percentage * 100).round();
}

class PokemonAbilityInfo {
  const PokemonAbilityInfo({
    required this.abilityId,
    required this.name,
    required this.effectSummary,
    required this.isHidden,
    required this.slot,
  });

  final int abilityId;
  final String name;
  final String effectSummary; // Máximo 160 caracteres (RF-DET-03)
  final bool isHidden;
  final int slot;

  /// Normaliza y acota la descripción entre 140 y 160 caracteres máximo sin cortar palabras.
  static String summarizeEffect(String rawText) {
    final cleaned = rawText
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) {
      return 'Sin descripción de efecto disponible localmente.';
    }
    if (cleaned.length <= 160) {
      return cleaned;
    }
    final slice = cleaned.substring(0, 157);
    final lastSpace = slice.lastIndexOf(' ');
    final cutIndex = lastSpace >= 135 ? lastSpace : 157;
    return '${cleaned.substring(0, cutIndex).trimRight()}...';
  }
}

class EvolutionNode {
  const EvolutionNode({
    required this.speciesId,
    required this.defaultPokemonId,
    required this.speciesName,
    this.evolvesFromSpeciesId,
    this.artworkUrl,
    this.triggerType,
    this.triggerDescription,
    this.children = const [],
  });

  final int speciesId;
  final int defaultPokemonId;
  final String speciesName;
  final int? evolvesFromSpeciesId;
  final String? artworkUrl;
  final String? triggerType;
  final String? triggerDescription;
  final List<EvolutionNode> children;
}

class EvolutionFamily {
  const EvolutionFamily({
    required this.chainId,
    required this.roots,
    required this.totalSpeciesCount,
  });

  final int chainId;
  final List<EvolutionNode> roots;
  final int totalSpeciesCount;

  /// RF-DET-04: Si solo existe 1 especie sin ramas, no evoluciona.
  bool get doesNotEvolve =>
      totalSpeciesCount <= 1 && (roots.isEmpty || roots.first.children.isEmpty);
}

class PokemonMoveEntry {
  const PokemonMoveEntry({
    required this.moveId,
    required this.name,
    required this.versionGroup,
    required this.learnMethod,
    required this.levelLearned,
    required this.typeName,
    required this.damageClass,
    this.power,
    this.accuracy,
    this.pp,
  });

  final int moveId;
  final String name;
  final String versionGroup;
  final String learnMethod; // level-up, machine, tutor, egg
  final int levelLearned;
  final String typeName;
  final String damageClass; // physical, special, status
  final int? power;
  final int? accuracy;
  final int? pp;
}

class PokemonVariety {
  const PokemonVariety({
    required this.pokemonId,
    required this.name,
    required this.formLabel,
    required this.isDefault,
    required this.types,
    this.officialArtworkUrl,
    this.spriteUrl,
  });

  final int pokemonId;
  final String name;
  final String formLabel;
  final bool isDefault;
  final List<String> types;
  final String? officialArtworkUrl;
  final String? spriteUrl;
}

class PokemonRegionGameInfo {
  const PokemonRegionGameInfo({
    required this.generationId,
    required this.regionName,
    required this.versionGroups,
  });

  final int generationId;
  final String regionName;
  final List<String> versionGroups;
}

class TypeMatchupSummary {
  const TypeMatchupSummary({
    required this.quadrupleWeak, // x4
    required this.doubleWeak, // x2
    required this.halfResistant, // x0.5
    required this.quarterResistant, // x0.25
    required this.immune, // x0
  });

  final List<String> quadrupleWeak;
  final List<String> doubleWeak;
  final List<String> halfResistant;
  final List<String> quarterResistant;
  final List<String> immune;

  /// RF-DET-06: Calcula multiplicadores defensivos exactos offline/online.
  factory TypeMatchupSummary.fromDefenderTypes(List<String> defenderTypes) {
    final normalized = defenderTypes
        .map((t) => t.toLowerCase().trim())
        .where(_allTypes.contains)
        .toList();

    final x4 = <String>[];
    final x2 = <String>[];
    final x05 = <String>[];
    final x025 = <String>[];
    final x0 = <String>[];

    for (final atk in _allTypes) {
      var multiplier = 1.0;
      for (final def in normalized) {
        multiplier *= (_chart[atk]?[def] ?? 1.0);
      }
      if (multiplier == 0.0) {
        x0.add(atk);
      } else if (multiplier >= 3.9) {
        x4.add(atk);
      } else if (multiplier >= 1.9) {
        x2.add(atk);
      } else if (multiplier <= 0.26) {
        x025.add(atk);
      } else if (multiplier <= 0.51) {
        x05.add(atk);
      }
    }

    return TypeMatchupSummary(
      quadrupleWeak: x4,
      doubleWeak: x2,
      halfResistant: x05,
      quarterResistant: x025,
      immune: x0,
    );
  }

  static const List<String> _allTypes = [
    'normal', 'fire', 'water', 'electric', 'grass', 'ice',
    'fighting', 'poison', 'ground', 'flying', 'psychic', 'bug',
    'rock', 'ghost', 'dragon', 'dark', 'steel', 'fairy',
  ];

  static const Map<String, Map<String, double>> _chart = {
    'normal': {'rock': 0.5, 'ghost': 0.0, 'steel': 0.5},
    'fire': {'fire': 0.5, 'water': 0.5, 'grass': 2.0, 'ice': 2.0, 'bug': 2.0, 'rock': 0.5, 'dragon': 0.5, 'steel': 2.0},
    'water': {'fire': 2.0, 'water': 0.5, 'grass': 0.5, 'ground': 2.0, 'rock': 2.0, 'dragon': 0.5},
    'electric': {'water': 2.0, 'electric': 0.5, 'grass': 0.5, 'ground': 0.0, 'flying': 2.0, 'dragon': 0.5},
    'grass': {'fire': 0.5, 'water': 2.0, 'grass': 0.5, 'poison': 0.5, 'ground': 2.0, 'flying': 0.5, 'bug': 0.5, 'rock': 2.0, 'dragon': 0.5, 'steel': 0.5},
    'ice': {'fire': 0.5, 'water': 0.5, 'grass': 2.0, 'ice': 0.5, 'ground': 2.0, 'flying': 2.0, 'dragon': 2.0, 'steel': 0.5},
    'fighting': {'normal': 2.0, 'ice': 2.0, 'poison': 0.5, 'flying': 0.5, 'psychic': 0.5, 'bug': 0.5, 'rock': 2.0, 'ghost': 0.0, 'dark': 2.0, 'steel': 2.0, 'fairy': 0.5},
    'poison': {'grass': 2.0, 'poison': 0.5, 'ground': 0.5, 'rock': 0.5, 'ghost': 0.5, 'steel': 0.0, 'fairy': 2.0},
    'ground': {'fire': 2.0, 'electric': 2.0, 'grass': 0.5, 'poison': 2.0, 'flying': 0.0, 'bug': 0.5, 'rock': 2.0, 'steel': 2.0},
    'flying': {'electric': 0.5, 'grass': 2.0, 'fighting': 2.0, 'bug': 2.0, 'rock': 0.5, 'steel': 0.5},
    'psychic': {'fighting': 2.0, 'poison': 2.0, 'psychic': 0.5, 'dark': 0.0, 'steel': 0.5},
    'bug': {'fire': 0.5, 'grass': 2.0, 'fighting': 0.5, 'poison': 0.5, 'flying': 0.5, 'psychic': 2.0, 'ghost': 0.5, 'dark': 2.0, 'steel': 0.5, 'fairy': 0.5},
    'rock': {'fire': 2.0, 'ice': 2.0, 'fighting': 0.5, 'ground': 0.5, 'flying': 2.0, 'bug': 2.0, 'steel': 0.5},
    'ghost': {'normal': 0.0, 'psychic': 2.0, 'ghost': 2.0, 'dark': 0.5},
    'dragon': {'dragon': 2.0, 'steel': 0.5, 'fairy': 0.0},
    'dark': {'fighting': 0.5, 'psychic': 2.0, 'ghost': 2.0, 'dark': 0.5, 'fairy': 0.5},
    'steel': {'fire': 0.5, 'water': 0.5, 'electric': 0.5, 'ice': 2.0, 'rock': 2.0, 'steel': 0.5, 'fairy': 2.0},
    'fairy': {'fire': 0.5, 'fighting': 2.0, 'poison': 0.5, 'dragon': 2.0, 'dark': 2.0, 'steel': 0.5},
  };
}

class PokemonDetail {
  const PokemonDetail({
    required this.pokemonId,
    required this.speciesId,
    required this.nationalDexNumber,
    required this.name,
    required this.types,
    required this.isFavorite,
    required this.hasFullDetail,
    this.officialArtworkUrl,
    this.officialArtworkShinyUrl,
    this.spriteUrl,
    this.spriteShinyUrl,
    this.heightMeters = 0.0,
    this.weightKg = 0.0,
    this.eggGroups = const [],
    this.stats = const [],
    this.abilities = const [],
    this.evolutionFamily,
    this.moves = const [],
    this.availableVersionGroups = const [],
    this.varieties = const [],
    this.regionGameInfo,
    this.updatedAt,
  });

  final int pokemonId;
  final int speciesId;
  final int nationalDexNumber;
  final String name;
  final List<String> types;
  final bool isFavorite;
  final bool hasFullDetail;
  final String? officialArtworkUrl;
  final String? officialArtworkShinyUrl;
  final String? spriteUrl;
  final String? spriteShinyUrl;
  final double heightMeters;
  final double weightKg;
  final List<String> eggGroups;
  final List<PokemonStat> stats;
  final List<PokemonAbilityInfo> abilities;
  final EvolutionFamily? evolutionFamily;
  final List<PokemonMoveEntry> moves;
  final List<String> availableVersionGroups;
  final List<PokemonVariety> varieties;
  final PokemonRegionGameInfo? regionGameInfo;
  final DateTime? updatedAt;

  /// RF-DET-01: Official-artwork primero; sprite como respaldo.
  String? primaryImageUrl({required bool shiny}) {
    if (shiny) {
      return officialArtworkShinyUrl ?? spriteShinyUrl ?? officialArtworkUrl ?? spriteUrl;
    }
    return officialArtworkUrl ?? spriteUrl;
  }

  /// RF-DET-09: Solo muestra alternancia shiny cuando existen recursos shiny.
  bool get hasShinyResources =>
      (officialArtworkShinyUrl != null && officialArtworkShinyUrl!.isNotEmpty) ||
      (spriteShinyUrl != null && spriteShinyUrl!.isNotEmpty);

  int get totalBaseStats =>
      stats.fold<int>(0, (sum, item) => sum + item.baseStat);

  TypeMatchupSummary get typeMatchups =>
      TypeMatchupSummary.fromDefenderTypes(types);

  PokemonDetail copyWith({
    EvolutionFamily? evolutionFamily,
    bool? isFavorite,
  }) {
    return PokemonDetail(
      pokemonId: pokemonId,
      speciesId: speciesId,
      nationalDexNumber: nationalDexNumber,
      name: name,
      types: types,
      isFavorite: isFavorite ?? this.isFavorite,
      hasFullDetail: hasFullDetail,
      officialArtworkUrl: officialArtworkUrl,
      officialArtworkShinyUrl: officialArtworkShinyUrl,
      spriteUrl: spriteUrl,
      spriteShinyUrl: spriteShinyUrl,
      heightMeters: heightMeters,
      weightKg: weightKg,
      eggGroups: eggGroups,
      stats: stats,
      abilities: abilities,
      evolutionFamily: evolutionFamily ?? this.evolutionFamily,
      moves: moves,
      availableVersionGroups: availableVersionGroups,
      varieties: varieties,
      regionGameInfo: regionGameInfo,
      updatedAt: updatedAt,
    );
  }
}