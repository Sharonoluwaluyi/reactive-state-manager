# reactive-state-manager

A reactive state management library for Dart built on streams and functional patterns. Features a generic `Store<S, A>`, composable middleware, memoized selectors, time-travel debugging with undo/redo, and a stream-based side-effect runner.

## Features

- **Store\<S, A\>** — Stream-backed state container with middleware chain, `select()` for derived streams
- **Middleware** — `LoggingMiddleware`, `ThunkMiddleware`, composable `MiddlewareChain`
- **MemoizedSelector** — Dirty-check memoization; `ComposedSelector` for derived state from multiple inputs
- **TimeTravelStore** — Extends `Store`; maintains history list with `undo()`, `redo()`, `jumpToState(i)`, configurable `maxHistory`
- **EffectRunner** — Functional side-effects via `Stream<A>` pipelines, `ofType<T>` filter helper
- **StateSlice + SliceRegistry** — Modular state slices with per-slice reducers assembled into root state
- **CombineReducers** — Assemble a root reducer from a map of slice reducers with identity-based change detection

## Quick Start

```bash
dart run example/main.dart
```

## Project Structure

```
reactive-state-manager/
├── lib/
│   ├── reactive_state_manager.dart  # barrel export
│   └── src/
│       ├── action.dart      # Action, TypedAction, BatchAction, AsyncAction wrappers
│       ├── reducer.dart     # Reducer typedef, CombineReducers
│       ├── middleware.dart  # Middleware typedef, LoggingMiddleware, ThunkMiddleware
│       ├── store.dart       # Store<S, A>
│       ├── selector.dart    # MemoizedSelector, ComposedSelector, createSelector
│       ├── time_travel.dart # TimeTravelStore with undo/redo
│       ├── effect.dart      # EffectRunner, ofType helper
│       └── slice.dart       # StateSlice, SliceRegistry
├── example/
│   └── main.dart            # Full demo: todos, filters, undo/redo, effects, thunk
└── pubspec.yaml
```
