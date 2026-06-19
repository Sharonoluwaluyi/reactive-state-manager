abstract class Action {
  const Action();

  String get type => runtimeType.toString();
}

abstract class TypedAction<T> extends Action {
  final T payload;

  const TypedAction(this.payload);
}

class ActionCreator<P, A extends TypedAction<P>> {
  final A Function(P payload) _factory;

  const ActionCreator(this._factory);

  A call(P payload) => _factory(payload);
}

extension ActionExtensions on Action {
  bool isType<T extends Action>() => this is T;

  T? tryCast<T extends Action>() => this is T ? this as T : null;
}

class BatchAction extends Action {
  final List<Action> actions;

  const BatchAction(this.actions);

  @override
  String get type => 'BatchAction';
}

class AsyncActionStart<T> extends TypedAction<String> {
  const AsyncActionStart(super.payload);

  @override
  String get type => 'AsyncActionStart<$T>';
}

class AsyncActionSuccess<T> extends TypedAction<T> {
  const AsyncActionSuccess(super.payload);

  @override
  String get type => 'AsyncActionSuccess<$T>';
}

class AsyncActionFailure<T> extends TypedAction<Object> {
  const AsyncActionFailure(super.payload);

  @override
  String get type => 'AsyncActionFailure<$T>';
}
