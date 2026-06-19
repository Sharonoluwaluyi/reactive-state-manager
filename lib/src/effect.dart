import 'dart:async';
import 'action.dart';
import 'store.dart';

typedef EffectFn<S, A extends Action> = Stream<A> Function(
  Stream<A> actions,
  Store<S, A> store,
);

class EffectRunner<S, A extends Action> {
  final Store<S, A> _store;
  final List<EffectFn<S, A>> _effects;
  final _actionController = StreamController<A>.broadcast();
  final List<StreamSubscription<A>> _subscriptions = [];

  EffectRunner({
    required Store<S, A> store,
    required List<EffectFn<S, A>> effects,
  })  : _store = store,
        _effects = effects;

  void start() {
    for (final effect in _effects) {
      final output = effect(_actionController.stream, _store);
      final sub = output.listen(
        _store.dispatch,
        onError: (Object err, StackTrace st) {
          Zone.current.handleUncaughtError(err, st);
        },
      );
      _subscriptions.add(sub);
    }
  }

  void notifyAction(A action) {
    if (!_actionController.isClosed) {
      _actionController.add(action);
    }
  }

  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    _subscriptions.clear();
    await _actionController.close();
  }
}

EffectFn<S, A> ofType<S, A extends Action, T extends A>(
  Stream<A> Function(Stream<T> typed, Store<S, A> store) handler,
) {
  return (actions, store) {
    final typed = actions.where((a) => a is T).cast<T>();
    return handler(typed, store);
  };
}
