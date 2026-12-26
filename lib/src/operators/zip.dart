import 'dart:collection';

import '../core/observable.dart';
import '../core/observer.dart';
import '../core/subscriber.dart';
import '../disposables/disposable.dart';
import '../observers/inner.dart';

extension ZipOperator<T> on Observable<Observable<T>> {
  /// Combines multiple Observables to create an Observable whose values are
  /// calculated from the next value of each of its input Observables.
  ///
  /// For example:
  ///
  /// ```dart
  /// [
  ///   ['a', 'b'].toObservable(),
  ///   [1, 2, 3].toObservable(),
  /// ].toObservable().zip().subscribe(Observer(next: print)); // prints ['a', 1], ['b', 2]
  /// ```
  Observable<List<T>> zip() => ZipObservable<T>(this);
}

class ZipObservable<T> implements Observable<List<T>> {
  new(this.delegate);

  final Observable<Observable<T>> delegate;

  @override
  Disposable subscribe(Observer<List<T>> observer) {
    final subscriber = ZipSubscriber<T>(observer);
    subscriber.add(delegate.subscribe(subscriber));
    return subscriber;
  }
}

class ZipSubscriber<T> extends Subscriber<Observable<T>>
    implements InnerEvents<T, int> {
  new(Observer<List<T>> super.observer);

  final List<Observable<T>> observables = [];
  final List<ListQueue<T>> pending = [];
  final Set<int> completed = {};

  @override
  void onNext(Observable<T> value) {
    observables.add(value);
    pending.add(ListQueue<T>());
  }

  @override
  void onComplete() {
    if (observables.isEmpty) {
      doComplete();
    } else {
      for (var i = 0; i < observables.length && !isDisposed; i++) {
        add(InnerObserver(this, observables[i], i));
      }
    }
  }

  @override
  void notifyNext(Disposable disposable, int index, T value) {
    pending[index].addLast(value);
    if (pending.every((each) => each.isNotEmpty)) {
      doNext(
        List.generate(
          pending.length,
          (i) => pending[i].removeFirst(),
          growable: false,
        ),
      );
      if (!isDisposed && completed.any((i) => pending[i].isEmpty)) {
        doComplete();
      }
    }
  }

  @override
  void notifyError(
    Disposable disposable,
    int index,
    Object error,
    StackTrace stackTrace,
  ) {
    doError(error, stackTrace);
  }

  @override
  void notifyComplete(Disposable disposable, int index) {
    completed.add(index);
    if (pending[index].isEmpty) {
      doComplete();
    }
  }
}
