typedef SelectorFn<S, T> = T Function(S state);

class MemoizedSelector<S, T> {
  final SelectorFn<S, T> _fn;
  late S _lastInput;
  late T _lastOutput;
  bool _initialized = false;
  int _computeCount = 0;

  MemoizedSelector(this._fn);

  T select(S state) {
    if (!_initialized || !identical(_lastInput, state)) {
      _lastOutput = _fn(state);
      _lastInput = state;
      _initialized = true;
      _computeCount++;
    }
    return _lastOutput;
  }

  T call(S state) => select(state);

  int get computeCount => _computeCount;

  void invalidate() {
    _initialized = false;
  }
}

class ComposedSelector<S, I1, I2, T> {
  final MemoizedSelector<S, I1> _s1;
  final MemoizedSelector<S, I2> _s2;
  final T Function(I1, I2) _projector;
  late I1 _lastI1;
  late I2 _lastI2;
  late T _lastOutput;
  bool _initialized = false;

  ComposedSelector(this._s1, this._s2, this._projector);

  T select(S state) {
    final i1 = _s1.select(state);
    final i2 = _s2.select(state);
    if (!_initialized ||
        !identical(i1, _lastI1) ||
        !identical(i2, _lastI2)) {
      _lastI1 = i1;
      _lastI2 = i2;
      _lastOutput = _projector(i1, i2);
      _initialized = true;
    }
    return _lastOutput;
  }

  T call(S state) => select(state);
}

MemoizedSelector<S, T> createSelector<S, T>(SelectorFn<S, T> fn) =>
    MemoizedSelector<S, T>(fn);

ComposedSelector<S, I1, I2, T> createSelector2<S, I1, I2, T>(
  MemoizedSelector<S, I1> s1,
  MemoizedSelector<S, I2> s2,
  T Function(I1, I2) projector,
) =>
    ComposedSelector<S, I1, I2, T>(s1, s2, projector);
