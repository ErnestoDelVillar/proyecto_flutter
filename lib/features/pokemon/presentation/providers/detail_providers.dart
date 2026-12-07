import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/di/providers.dart';
import '../../domain/entities/pokemon_detail.dart';

enum MoveSortMode { level, name }

class PokemonDetailViewState {
  const PokemonDetailViewState({
    required this.activePokemonId,
    this.isShiny = false,
    this.selectedVersionGroup,
    this.selectedLearnMethod = 'level-up',
    this.moveSortMode = MoveSortMode.level,
    this.isSyncing = false,
    this.passedEvolutionChain,
  });

  final int activePokemonId;
  final bool isShiny;
  final String? selectedVersionGroup;
  final String selectedLearnMethod; // 'level-up' por defecto (RF-DET-05)
  final MoveSortMode moveSortMode;
  final bool isSyncing;
  final EvolutionFamily? passedEvolutionChain;

  PokemonDetailViewState copyWith({
    int? activePokemonId,
    bool? isShiny,
    String? selectedVersionGroup,
    bool clearVersionGroup = false,
    String? selectedLearnMethod,
    MoveSortMode? moveSortMode,
    bool? isSyncing,
    EvolutionFamily? passedEvolutionChain,
  }) {
    return PokemonDetailViewState(
      activePokemonId: activePokemonId ?? this.activePokemonId,
      isShiny: isShiny ?? this.isShiny,
      selectedVersionGroup: clearVersionGroup
          ? null
          : (selectedVersionGroup ?? this.selectedVersionGroup),
      selectedLearnMethod: selectedLearnMethod ?? this.selectedLearnMethod,
      moveSortMode: moveSortMode ?? this.moveSortMode,
      isSyncing: isSyncing ?? this.isSyncing,
      passedEvolutionChain: passedEvolutionChain ?? this.passedEvolutionChain,
    );
  }
}

class PokemonDetailController extends StateNotifier<PokemonDetailViewState> {
  PokemonDetailController(
    this._ref,
    int initialPokemonId, {
    EvolutionFamily? passedEvolutionChain,
  }) : super(
          PokemonDetailViewState(
            activePokemonId: initialPokemonId,
            passedEvolutionChain: passedEvolutionChain,
          ),
        ) {
    _syncCurrent(skipChain: passedEvolutionChain != null);
  }

  final Ref _ref;

  Future<void> _syncCurrent({bool skipChain = false}) async {
    state = state.copyWith(isSyncing: true);
    try {
      await _ref.read(pokemonRepositoryProvider).syncPokemonDetail(
            state.activePokemonId,
            skipEvolutionChain: skipChain,
          );
    } finally {
      if (mounted) {
        state = state.copyWith(isSyncing: false);
      }
    }
  }

  void refresh() => _syncCurrent(skipChain: false);

  /// RF-DET-08: Cambiar variante/forma (Alolan, Galarian, Mega, etc.)
  void selectVariety(int varietyPokemonId, {EvolutionFamily? currentChain}) {
    if (varietyPokemonId == state.activePokemonId) return;
    state = state.copyWith(
      activePokemonId: varietyPokemonId,
      isShiny: false,
      clearVersionGroup: true,
      selectedLearnMethod: 'level-up',
      passedEvolutionChain: currentChain ?? state.passedEvolutionChain,
    );
    _syncCurrent(skipChain: true);
  }

  /// RF-DET-09: Alternar visualización Shiny
  void toggleShiny() {
    state = state.copyWith(isShiny: !state.isShiny);
  }

  void selectVersionGroup(String versionGroup) {
    state = state.copyWith(selectedVersionGroup: versionGroup);
  }

  void selectLearnMethod(String method) {
    state = state.copyWith(selectedLearnMethod: method);
  }

  void setMoveSortMode(MoveSortMode mode) {
    state = state.copyWith(moveSortMode: mode);
  }

  Future<void> toggleFavorite() async {
    await _ref
        .read(pokemonRepositoryProvider)
        .toggleFavorite(state.activePokemonId);
  }
}

final pokemonDetailControllerProvider = StateNotifierProvider.autoDispose
    .family<PokemonDetailController, PokemonDetailViewState, ({int id, EvolutionFamily? chain})>(
  (ref, args) => PokemonDetailController(
    ref,
    args.id,
    passedEvolutionChain: args.chain,
  ),
);

final pokemonDetailStreamProvider =
    StreamProvider.autoDispose.family<PokemonDetail?, int>((ref, pokemonId) {
  return ref.watch(pokemonRepositoryProvider).watchPokemonDetail(pokemonId);
});