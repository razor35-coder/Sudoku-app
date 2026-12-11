/// Cooperative cancellation used to enforce time budgets inside long-running
/// engine operations (solver search, logical grading, generation).
library;

/// Returns true when the current operation must stop.
typedef CancellationCheck = bool Function();

/// Thrown by solver/grader when a [CancellationCheck] reports true.
/// The generator converts it into `GenerationFailure(timedOut: true)`.
class OperationCancelled implements Exception {
  const OperationCancelled();
  @override
  String toString() => 'OperationCancelled';
}

/// How often (in search nodes) the solver polls its [CancellationCheck].
/// Must be a power of two.
const int solverCancelPollInterval = 256;
