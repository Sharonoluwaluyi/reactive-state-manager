import 'action.dart';
import 'store.dart';

typedef Middleware<S, A extends Action> = void Function(
  Store<S, A> store,
  A action,
  void Function(A) next,
);

class LoggingMiddleware<S, A extends Action> {
  final void Function(String message) _logger;

  LoggingMiddleware({void Function(String message)? logger})
      : _logger = logger ?? _defaultLogger;

  static void _defaultLogger(String message) => print(message);

  void call(Store<S, A> store, A action, void Function(A) next) {
    _logger('[Action] ${action.type}');
    _logger('[Before] ${store.state}');
    next(action);
    _logger('[After]  ${store.state}');
  }
}

class ThunkMiddleware<S, A extends Action> {
  void call(Store<S, A> store, dynamic action, void Function(dynamic) next) {
    if (action is Function) {
      action(store.dispatch, () => store.state);
    } else {
      next(action as A);
    }
  }
}

class MiddlewareChain<S, A extends Action> {
  final List<Middleware<S, A>> _chain;

  const MiddlewareChain(this._chain);

  void Function(A) build(Store<S, A> store, void Function(A) finalNext) {
    var next = finalNext;
    for (final mw in _chain.reversed) {
      final capturedNext = next;
      next = (A action) => mw(store, action, capturedNext);
    }
    return next;
  }
}

Middleware<S, A> loggingMiddleware<S, A extends Action>({
  void Function(String)? logger,
}) {
  final mw = LoggingMiddleware<S, A>(logger: logger);
  return mw.call;
}

Middleware<S, A> thunkMiddleware<S, A extends Action>() {
  final mw = ThunkMiddleware<S, A>();
  return (store, action, next) => mw.call(store, action, next);
}
