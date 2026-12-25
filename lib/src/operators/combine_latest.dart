import '../core/observable.dart';
import '../core/observer.dart';
import '../core/subscriber.dart';
import '../disposables/disposable.dart';
import '../observers/inner.dart';

extension CombineLatestOperator<T> on Observable<Observable<T>> {
  /// Combines multiple sources to create an [Observable] whose values are
  /// calculated from the latest values of each of its inputs.
  ///
  ///
  /// For example:
  ///
  /// ```dart
  /// [
  ///   just('a'),
  ///   just('b'),
  /// ].toObservable().combineLatest().subscribe(Observer(next: print)); // prints ['a', 'b']
  /// ```
  Observable<List<T>> combineLatest() => CombineLatestObservable<T>(this);
}

class CombineLatestObservable<T> implements Observable<List<T>> {
  new(this.delegate);

  final Observable<Observable<T>> delegate;

  @override
  Disposable subscribe(Observer<List<T>> observer) {
    final subscriber = CombineLatestSubscriber<T>(observer);
    subscriber.add(delegate.subscribe(subscriber));
    return subscriber;
  }
}

class CombineLatestSubscriber<T> extends Subscriber<Observable<T>>
    implements InnerEvents<T, int> {
  new(Observer<List<T>> super.destination);

  final List<Observable<T>> observables = [];
  final List<bool> hasValues = [];
  final List<T?> values = [];

  int active = 0;
  int pending = 0;

  @override
  void onNext(Observable<T> value) {
    observables.add(value);
    hasValues.add(false);
    values.add(null);
    active++;
    pending++;
  }

  @override
  void onComplete() {
    if (active == 0) {
      doComplete();
    } else {
      for (var i = 0; i < observables.length && !isDisposed; i++) {
        add(InnerObserver<T, int>(this, observables[i], i));
      }
    }
  }

  @override
  void notifyNext(Disposable disposable, int index, T value) {
    values[index] = value;
    if (!hasValues[index]) {
      pending--;
      hasValues[index] = true;
    }
    if (pending == 0) {
      doNext(values.cast<T>().toList(growable: false));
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
    active--;
    // Without a value there can never be a combination.
    if (active == 0 || !hasValues[index]) {
      doComplete();
    }
  }
}
