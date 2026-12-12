/// Public API of the Sudoku core package.
library;

export 'src/engine/budget.dart';
export 'src/engine/candidate_board.dart' show CandidateBoard;
export 'src/engine/difficulty.dart';
export 'src/engine/generator.dart';
export 'src/engine/geometry.dart'
    show
        allDigits,
        cellCount,
        rowOf,
        colOf,
        boxOf,
        units,
        peers,
        digitsOf,
        popcount,
        sees;
export 'src/engine/grader.dart';
export 'src/engine/hint.dart';
export 'src/engine/puzzle.dart';
export 'src/engine/rng.dart' show Rng, deriveSeed, fmix32;
export 'src/engine/solver.dart';
export 'src/engine/technique.dart';
export 'src/engine/validator.dart';
export 'src/game/game_session.dart';
