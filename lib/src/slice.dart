import 'action.dart';
import 'reducer.dart';

class SliceAction<T> extends TypedAction<T> {
  final String namespace;

  const SliceAction(this.namespace, super.payload);

  @override
  String get type => '$namespace/${runtimeType.toString()}';
}

class StateSlice<S, A extends Action> {
  final String name;
  final S initialState;
  final Reducer<S, A> _reducer;

  const StateSlice({
    required this.name,
    required this.initialState,
    required Reducer<S, A> reducer,
  }) : _reducer = reducer;

  S reduce(S state, A action) => _reducer(state, action);

  Reducer<S, A> get reducer => _reducer;
}

class SliceRegistry<RootState, A extends Action> {
  final Map<String, StateSlice<dynamic, A>> _slices = {};
  final RootState Function(Map<String, dynamic>) _assembler;
  final Map<String, dynamic> Function(RootState) _disassembler;

  SliceRegistry({
    required RootState Function(Map<String, dynamic>) assembler,
    required Map<String, dynamic> Function(RootState) disassembler,
  })  : _assembler = assembler,
        _disassembler = disassembler;

  void register(StateSlice<dynamic, A> slice) {
    _slices[slice.name] = slice;
  }

  RootState reduce(RootState state, A action) {
    final current = _disassembler(state);
    final next = <String, dynamic>{};
    var changed = false;

    for (final entry in _slices.entries) {
      final key = entry.key;
      final slice = entry.value;
      final currentSlice = current[key];
      final nextSlice = slice.reduce(currentSlice, action);
      next[key] = nextSlice;
      if (!identical(currentSlice, nextSlice)) {
        changed = true;
      }
    }

    return changed ? _assembler(next) : state;
  }

  List<String> get sliceNames => List.unmodifiable(_slices.keys);
}
