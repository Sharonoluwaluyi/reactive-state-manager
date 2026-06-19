import 'dart:async';
import 'action.dart';
import 'reducer.dart';
import 'middleware.dart';

class TimeTravelStore<S, A extends Action> {
  S _state;
  final Reducer<S, A> _reducer;
  final _stateController = StreamController<S>.broadcast();
  final List<Middleware<S, A>> _middlewares;
  final List<S> _history;
  int _currentIndex;
  final int _maxHistory;

  TimeTravelStore({
    required S initialState,
    required Reducer<S, A> reducer,
    List<Middleware<S, A>> middlewares = const [],
    int maxHistory = 100,
  })  : _state = initialState,
        _reducer = reducer,
        _middlewares = List.unmodifiable(middlewares),
        _history = [initialState],
        _currentIndex = 0,
        _maxHistory = maxHistory;

  S get state => _state;
  Stream<S> get stream => _stateController.stream;
  bool get canUndo => _currentIndex > 0;
  bool get canRedo => _currentIndex < _history.length - 1;
  int get historyLength => _history.length;
  int get currentIndex => _currentIndex;
  List<S> get history => List.unmodifiable(_history);

  void dispatch(A action) {
    void applyAction(A a) {
      final next = _reducer(_state, a);
      if (!identical(next, _state)) {
        _state = next;
        _stateController.add(_state);

        if (_currentIndex < _history.length - 1) {
          _history.removeRange(_currentIndex + 1, _history.length);
        }
        _history.add(_state);
        if (_history.length > _maxHistory) {
          _history.removeAt(0);
        } else {
          _currentIndex++;
        }
      }
    }

    if (_middlewares.isEmpty) {
      applyAction(action);
      return;
    }

    var next = applyAction;
    for (final mw in _middlewares.reversed) {
      final capturedNext = next;
      next = (A a) => mw(this as dynamic, a, capturedNext);
    }
    next(action);
  }

  void undo() {
    if (!canUndo) return;
    _currentIndex--;
    _state = _history[_currentIndex];
    _stateController.add(_state);
  }

  void redo() {
    if (!canRedo) return;
    _currentIndex++;
    _state = _history[_currentIndex];
    _stateController.add(_state);
  }

  void jumpToState(int index) {
    if (index < 0 || index >= _history.length) {
      throw RangeError.range(index, 0, _history.length - 1, 'index');
    }
    _currentIndex = index;
    _state = _history[_currentIndex];
    _stateController.add(_state);
  }

  Stream<T> select<T>(T Function(S state) selector) {
    return stream.map(selector).distinct();
  }

  void dispose() {
    _stateController.close();
  }
}
