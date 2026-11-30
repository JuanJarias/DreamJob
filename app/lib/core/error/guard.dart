import 'dart:async';
import 'failure.dart';

typedef ErrorDescriber = String? Function(Object error);

/// Runs a data source call and converts any error into a [Failure], so the
/// domain and presentation layers never see Supabase or HTTP exceptions.
Future<T> guardFailure<T>(
  Future<T> Function() action,
  ErrorDescriber describe,
) async {
  try {
    return await action();
  } on Failure {
    rethrow;
  } catch (error) {
    throw Failure(describe(error));
  }
}

/// Same as [guardFailure] for streams.
Stream<T> guardFailureStream<T>(Stream<T> stream, ErrorDescriber describe) {
  return stream.transform(
    StreamTransformer<T, T>.fromHandlers(
      handleError: (error, stackTrace, sink) {
        sink.addError(
          error is Failure ? error : Failure(describe(error)),
          stackTrace,
        );
      },
    ),
  );
}
