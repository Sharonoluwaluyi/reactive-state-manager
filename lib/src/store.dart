import 'dart:async';
import 'action.dart';
import 'reducer.dart';
import 'middleware.dart';

class Store<S, A extends Action> {
  S _state;
  final Reducer<S, A> _reducer;
  final _stateController = StreamController<S>.broadcast();
  final List<Middleware<S, A>> _middlewares;
  bool _isDispatching = false;

  Store({
    required S initialState,
    required Reducer<S, A> reducer,
    List<Middleware<S, A>> middlewares = const [],
  })  : _state = initialState,
        _reducer = reducer,
        _middlewares = List.unmodifiable(middlewares);

  S get state => _state;

  Stream<S> get stream => _stateController.stream;

  Stream<T> select<T>(T Function(S state) selector) {
    return stream.map(selector).distinct();
  }

  void dispatch(A action) {
    if (_isDispatching) {
      throw StateError('Cannot dispatch while a dispatch is in progress.');
    }

    void next(A a) {
      _isDispatching = true;
      try {
        final next = _reducer(_state, a);
        if (!identical(next, _state)) {
          _state = next;
          _stateController.add(_state);
        }
      } finally {
        _isDispatching = false;
      }
    }

    if (_middlewares.isEmpty) {
      next(action);
      return;
    }

    final chain = _buildChain(next);
    chain(action);
  }

  void Function(A) _buildChain(void Function(A) finalNext) {
    var next = finalNext;
    for (final mw in _middlewares.reversed) {
      final capturedNext = next;
      next = (A action) => mw(this, action, capturedNext);
    }
    return next;
  }

  Future<void> dispatchAsync(Future<A> Function() thunk) async {
    final action = await thunk();
    dispatch(action);
  }

  void dispose() {
    _stateController.close();
  }
}
