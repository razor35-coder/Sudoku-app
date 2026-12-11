/// Deterministic, platform-portable pseudo random number generation.
///
/// xoshiro128** (4 x 32-bit state) with explicit 32-bit arithmetic, so the
/// results are identical on the Dart VM and AOT, and bit-identical to the QA
/// reference implementation (qa_reference/sudoku_ref.py).
///
/// Generator attempts use [Rng.forAttempt]: the state is an injective
/// function of (seed, attempt), so two distinct pairs never share a stream.
/// This fixes REG-001 (qa_reference/reports/regression_cases.json), where a
/// linear seed+attempt mix let two seeds produce the same puzzle.
library;

const int _mask32 = 0xFFFFFFFF;

/// 32-bit wrapping multiplication (unsigned result). Splits operands so
/// intermediate values stay below 2^53.
int imul32(int a, int b) {
  final ah = (a >> 16) & 0xFFFF;
  final al = a & 0xFFFF;
  final bh = (b >> 16) & 0xFFFF;
  final bl = b & 0xFFFF;
  final high = ((ah * bl + al * bh) & 0xFFFF) * 65536;
  return (al * bl + high) & _mask32;
}

/// MurmurHash3 finalizer — a bijection on 32-bit integers.
int fmix32(int h) {
  var x = h & _mask32;
  x ^= x >> 16;
  x = imul32(x, 0x85EBCA6B);
  x ^= x >> 13;
  x = imul32(x, 0xC2B2AE35);
  x ^= x >> 16;
  return x;
}

int _rotl(int x, int k) => ((x << k) | (x >> (32 - k))) & _mask32;

/// Non-linear 32-bit seed derivation for seed schedules (daily challenges,
/// QA plans). Injective in [seed] for a fixed [salt].
int deriveSeed(int seed, int salt) =>
    fmix32((seed ^ fmix32((salt + 0x632BE5AB) & _mask32)) & _mask32);

/// xoshiro128** generator.
class Rng {
  /// General-purpose stream for [seed] (optionally separated by [salt]).
  Rng(int seed, [int salt = 0]) {
    final s = seed & _mask32;
    final t = salt & _mask32;
    _s0 = fmix32(s ^ 0x9E3779B9);
    _s1 = fmix32(s ^ 0x7F4A7C15);
    _s2 = fmix32(t ^ 0x85EBCA6B);
    _s3 = fmix32(t ^ 0xC2B2AE35);
    if ((_s0 | _s1 | _s2 | _s3) == 0) _s0 = 1;
  }

  /// Stream for generator attempt [attempt] of puzzle [seed].
  factory Rng.forAttempt(int seed, int attempt) => Rng(seed, attempt + 1);

  int _s0 = 0;
  int _s1 = 0;
  int _s2 = 0;
  int _s3 = 0;

  /// Current state words (diagnostics and tests).
  List<int> get state => [_s0, _s1, _s2, _s3];

  /// Next unsigned 32-bit value.
  int nextUint32() {
    final result = imul32(_rotl(imul32(_s1, 5), 7), 9);
    final t = (_s1 << 9) & _mask32;
    _s2 ^= _s0;
    _s3 ^= _s1;
    _s1 ^= _s2;
    _s0 ^= _s3;
    _s2 ^= t;
    _s3 = _rotl(_s3, 11);
    return result;
  }

  /// Integer in [0, n) via multiply-high; integer division stays portable.
  int nextInt(int n) {
    assert(n > 0 && n <= 0x7FFFFFFF);
    return (nextUint32() * n) ~/ 4294967296;
  }

  /// In-place Fisher–Yates shuffle.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
