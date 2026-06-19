import 'action.dart';

typedef Reducer<S, A extends Action> = S Function(S state, A action);

class CombineReducers<S, A extends Action> {
  final Map<String, Reducer<dynamic, A>> _reducers;
  final S Function(Map<String, dynamic> slices) _assembler;
  final Map<String, dynamic> Function(S state) _disassembler;

  CombineReducers({
    required Map<String, Reducer<dynamic, A>> reducers,
    required S Function(Map<String, dynamic> slices) assembler,
    required Map<String, dynamic> Function(S state) disassembler,
  })  : _reducers = reducers,
        _assembler = assembler,
        _disassembler = disassembler;

  S call(S state, A action) {
    final slices = _disassembler(state);
    bool changed = false;
    final nextSlices = <String, dynamic>{};

    for (final entry in _reducers.entries) {
      final key = entry.key;
      final reducer = entry.value;
      final currentSlice = slices[key];
      final nextSlice = reducer(currentSlice, action);
      nextSlices[key] = nextSlice;
      if (!identical(currentSlice, nextSlice)) {
        changed = true;
      }
    }

    return changed ? _assembler(nextSlices) : state;
  }

  Reducer<S, A> get reducer => call;
}

class IdentityReducer<S, A extends Action> {
  S call(S state, A action) => state;
}

Reducer<S, A> withDefaultState<S, A extends Action>(
  S defaultState,
  Reducer<S, A> reducer,
) {
  return (S? state, A action) => reducer(state ?? defaultState, action);
}
