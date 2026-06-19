import 'dart:async';
import '../lib/reactive_state_manager.dart';

// ── State ─────────────────────────────────────────────────────────────────────

class TodoItem {
  final String id;
  final String text;
  final bool completed;

  const TodoItem({required this.id, required this.text, this.completed = false});

  TodoItem copyWith({String? text, bool? completed}) =>
      TodoItem(id: id, text: text ?? this.text, completed: completed ?? this.completed);

  @override
  String toString() => 'Todo($id: "$text", done=$completed)';
}

enum VisibilityFilter { all, active, completed }

class AppState {
  final List<TodoItem> todos;
  final VisibilityFilter filter;
  final bool loading;
  final String? error;

  const AppState({
    this.todos = const [],
    this.filter = VisibilityFilter.all,
    this.loading = false,
    this.error,
  });

  AppState copyWith({
    List<TodoItem>? todos,
    VisibilityFilter? filter,
    bool? loading,
    String? error,
  }) =>
      AppState(
        todos: todos ?? this.todos,
        filter: filter ?? this.filter,
        loading: loading ?? this.loading,
        error: error ?? this.error,
      );

  @override
  String toString() => 'AppState(todos=${todos.length}, filter=$filter, loading=$loading)';
}

// ── Actions ───────────────────────────────────────────────────────────────────

class AddTodo extends TypedAction<String> {
  const AddTodo(super.payload);
}

class ToggleTodo extends TypedAction<String> {
  const ToggleTodo(super.payload);
}

class RemoveTodo extends TypedAction<String> {
  const RemoveTodo(super.payload);
}

class SetFilter extends TypedAction<VisibilityFilter> {
  const SetFilter(super.payload);
}

class SetLoading extends TypedAction<bool> {
  const SetLoading(super.payload);
}

class LoadTodosSuccess extends TypedAction<List<TodoItem>> {
  const LoadTodosSuccess(super.payload);
}

// ── Reducer ───────────────────────────────────────────────────────────────────

int _nextId = 1;

AppState appReducer(AppState state, Action action) {
  if (action is AddTodo) {
    final todo = TodoItem(id: '${_nextId++}', text: action.payload);
    return state.copyWith(todos: [...state.todos, todo]);
  }
  if (action is ToggleTodo) {
    return state.copyWith(
      todos: state.todos
          .map((t) => t.id == action.payload ? t.copyWith(completed: !t.completed) : t)
          .toList(),
    );
  }
  if (action is RemoveTodo) {
    return state.copyWith(todos: state.todos.where((t) => t.id != action.payload).toList());
  }
  if (action is SetFilter) {
    return state.copyWith(filter: action.payload);
  }
  if (action is SetLoading) {
    return state.copyWith(loading: action.payload);
  }
  if (action is LoadTodosSuccess) {
    return state.copyWith(todos: action.payload, loading: false);
  }
  return state;
}

// ── Selectors ─────────────────────────────────────────────────────────────────

final selectTodos = createSelector<AppState, List<TodoItem>>((s) => s.todos);
final selectFilter = createSelector<AppState, VisibilityFilter>((s) => s.filter);

final selectVisibleTodos =
    createSelector2<AppState, List<TodoItem>, VisibilityFilter, List<TodoItem>>(
  selectTodos,
  selectFilter,
  (todos, filter) => switch (filter) {
    VisibilityFilter.active => todos.where((t) => !t.completed).toList(),
    VisibilityFilter.completed => todos.where((t) => t.completed).toList(),
    VisibilityFilter.all => todos,
  },
);

final selectPendingCount =
    createSelector<AppState, int>((s) => s.todos.where((t) => !t.completed).length);

// ── Main ──────────────────────────────────────────────────────────────────────

void main() async {
  print('=== reactive-state-manager demo ===\n');

  // ── 1. Store + logging middleware ──────────────────────────────────────────
  print('--- 1. Store + LoggingMiddleware ---');

  final store = Store<AppState, Action>(
    initialState: const AppState(),
    reducer: appReducer,
    middlewares: [
      loggingMiddleware<AppState, Action>(logger: (msg) => print('  LOG: $msg')),
    ],
  );

  store.dispatch(const AddTodo('Learn Dart'));
  store.dispatch(const AddTodo('Build a reactive store'));
  print('State after 2 adds: ${store.state}\n');

  // ── 2. Selectors ──────────────────────────────────────────────────────────
  print('--- 2. Memoized Selectors ---');

  final todos = selectTodos.select(store.state);
  print('All todos: $todos');
  print('Pending  : ${selectPendingCount.select(store.state)}');

  store.dispatch(ToggleTodo(todos.first.id));
  store.dispatch(const SetFilter(VisibilityFilter.active));

  final active = selectVisibleTodos.select(store.state);
  print('Active (filter=active): $active\n');

  // ── 3. Time-travel store ───────────────────────────────────────────────────
  print('--- 3. TimeTravelStore (undo/redo) ---');

  final tt = TimeTravelStore<AppState, Action>(
    initialState: const AppState(),
    reducer: appReducer,
    maxHistory: 50,
  );

  tt.dispatch(const AddTodo('Task A'));
  tt.dispatch(const AddTodo('Task B'));
  tt.dispatch(const AddTodo('Task C'));

  print('History length: ${tt.historyLength}');
  print('Current todos : ${tt.state.todos.map((t) => t.text).toList()}');

  tt.undo();
  print('After undo    : ${tt.state.todos.map((t) => t.text).toList()}');
  tt.undo();
  print('After undo    : ${tt.state.todos.map((t) => t.text).toList()}');
  tt.redo();
  print('After redo    : ${tt.state.todos.map((t) => t.text).toList()}');
  tt.jumpToState(0);
  print('jumpToState(0): ${tt.state.todos.length} todos\n');

  // ── 4. Stream subscription ─────────────────────────────────────────────────
  print('--- 4. Stream + select ---');

  final pendingStream = store.select(selectPendingCount.select);
  final sub = pendingStream.listen((count) => print('  pending changed → $count'));

  store.dispatch(const SetFilter(VisibilityFilter.all));
  store.dispatch(const AddTodo('New task 1'));
  store.dispatch(const AddTodo('New task 2'));

  await Future.delayed(Duration.zero);
  await sub.cancel();
  print('');

  // ── 5. Effect runner ───────────────────────────────────────────────────────
  print('--- 5. EffectRunner ---');

  final effectStore = Store<AppState, Action>(
    initialState: const AppState(),
    reducer: appReducer,
  );

  final logEffect = ofType<AppState, Action, AddTodo>(
    (typed, store) => typed.map((a) {
      print('  Effect: captured AddTodo("${a.payload}") → resetting filter');
      return const SetFilter(VisibilityFilter.all);
    }),
  );

  final runner = EffectRunner<AppState, Action>(
    store: effectStore,
    effects: [logEffect],
  );
  runner.start();

  effectStore.dispatch(const AddTodo('Side-effect task'));
  runner.notifyAction(const AddTodo('Side-effect task'));

  await Future.delayed(Duration.zero);
  await runner.dispose();
  print('');

  // ── 6. Async thunk ─────────────────────────────────────────────────────────
  print('--- 6. Async thunk ---');

  final thunkStore = Store<AppState, Action>(
    initialState: const AppState(),
    reducer: appReducer,
  );

  await _loadTodosThunk(thunkStore);
  print('After thunk: ${thunkStore.state.todos.length} todos loaded\n');

  store.dispose();
  tt.dispose();
  effectStore.dispose();
  thunkStore.dispose();

  print('=== demo complete ===');
}

Future<void> _loadTodosThunk(Store<AppState, Action> store) async {
  store.dispatch(const SetLoading(true));
  await Future.delayed(const Duration(milliseconds: 80));
  final fetched = [
    TodoItem(id: '${_nextId++}', text: 'Review open PRs'),
    TodoItem(id: '${_nextId++}', text: 'Write integration tests'),
    TodoItem(id: '${_nextId++}', text: 'Deploy to staging'),
  ];
  store.dispatch(LoadTodosSuccess(fetched));
  print('  Loaded ${fetched.length} remote todos');
}
