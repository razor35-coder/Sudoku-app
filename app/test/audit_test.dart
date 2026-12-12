// Regression tests for the pre-release audit (Phase 1): save-slot
// separation, Continue selection, daily handling, hint limit, Premium
// purchase states and the periodic clock checkpoint.
import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:sudoku_app/app/config.dart';
import 'package:sudoku_app/services/game_repository.dart';
import 'package:sudoku_app/services/premium.dart';
import 'package:sudoku_app/services/puzzle_service.dart';
import 'package:sudoku_app/services/storage.dart';
import 'package:sudoku_app/state/game_controller.dart';
import 'package:sudoku_core/sudoku_core.dart';

import 'helpers.dart';

void solveGame(GameSession s) {
  for (var i = 0; i < 81; i++) {
    if (s.value(i) == 0) s.enterValue(i, s.puzzle.solution[i]);
  }
}

void failGame(GameSession s) {
  var wrong = 0;
  for (var i = 0; i < 81 && !s.isFinished; i++) {
    if (s.value(i) != 0) continue;
    s.enterValue(i, s.puzzle.solution[i] % 9 + 1);
    wrong++;
  }
  expect(s.status, GameStatus.failed, reason: 'after $wrong wrong entries');
}

/// In-memory stand-in for the store plugin.
class FakeIap implements InAppPurchase {
  FakeIap({this.available = true, this.product = true});

  final bool available;
  final bool product;
  final _purchases = StreamController<List<PurchaseDetails>>.broadcast();
  int restoreCalls = 0;
  int completed = 0;
  bool throwOnBuy = false;

  void emit(PurchaseStatus status, {String id = AppConfig.premiumProductId}) {
    final p = PurchaseDetails(
      productID: id,
      verificationData: PurchaseVerificationData(
          localVerificationData: '', serverVerificationData: '', source: 'test'),
      transactionDate: '0',
      status: status,
    )..pendingCompletePurchase = status != PurchaseStatus.pending;
    if (status == PurchaseStatus.error) {
      p.error = IAPError(source: 'test', code: 'x', message: 'declined');
    }
    _purchases.add([p]);
  }

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => _purchases.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> identifiers) async =>
      ProductDetailsResponse(
        productDetails: [
          if (product)
            ProductDetails(
              id: AppConfig.premiumProductId,
              title: 'Premium',
              description: 'Premium',
              price: '₺99,99',
              rawPrice: 99.99,
              currencyCode: 'TRY',
            ),
        ],
        notFoundIDs: product ? const [] : identifiers.toList(),
      );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async {
    if (throwOnBuy) throw StateError('purchase already pending');
    return true;
  }

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async => completed++;

  @override
  Future<void> restorePurchases({String? applicationUserName}) async => restoreCalls++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  group('save slots and Continue', () {
    test('daily and level games are separate saves', () async {
      final app = testApp();
      final level = await app.newGame(GameSlot.level(Difficulty.medium));
      final (dSlot, daily) = await app.dailyGame();
      expect(dSlot.isDaily, isTrue);
      expect(daily.puzzle.id, isNot(level.puzzle.id));
      expect(app.games.load(GameSlot.level(Difficulty.medium))!.puzzle.id, level.puzzle.id);
      expect(app.games.load(dSlot)!.puzzle.id, daily.puzzle.id);
    });

    test('finishing one game does not hide another unfinished game', () async {
      final app = testApp();
      final medium = GameSlot.level(Difficulty.medium);
      final m = await app.newGame(medium);
      final (dSlot, daily) = await app.dailyGame();
      solveGame(daily);
      await app.games.save(dSlot, daily); // most recent save is finished
      final last = app.games.lastUnfinished();
      expect(last, isNotNull);
      expect(last!.$1, medium);
      expect(last.$2.puzzle.id, m.puzzle.id);
    });

    test('Continue follows the most recently played game', () async {
      final app = testApp();
      final easy = GameSlot.level(Difficulty.easy);
      final hard = GameSlot.level(Difficulty.hard);
      final e = await app.newGame(easy);
      await app.newGame(hard);
      expect(app.games.lastUnfinished()!.$1, hard);
      await app.games.save(easy, e); // played easy again
      expect(app.games.lastUnfinished()!.$1, easy);
    });

    test('legacy single pointer (game.last) still resolves', () async {
      final store = MemoryStore();
      final app = testApp(store: store);
      final slot = GameSlot.level(Difficulty.easy);
      await app.newGame(slot);
      await store.remove('game.recent');
      await store.setString('game.last', slot.key);
      expect(testApp(store: store).games.lastUnfinished()!.$1, slot);
    });

    test('startup prunes finished past dailies only', () async {
      final store = MemoryStore();
      final yesterday = testApp(store: store, clock: () => DateTime(2026, 12, 13, 9));
      final (ySlot, yDaily) = await yesterday.dailyGame();
      solveGame(yDaily);
      await yesterday.games.save(ySlot, yDaily);
      final older = testApp(store: store, clock: () => DateTime(2026, 12, 12, 9));
      final (oSlot, _) = await older.dailyGame(); // left unfinished

      final today = testApp(store: store); // 2026-12-14
      final (tSlot, tDaily) = await today.dailyGame();
      solveGame(tDaily);
      await today.games.save(tSlot, tDaily);
      await today.init();

      expect(store.getString(ySlot.key), isNull, reason: 'finished, past day');
      expect(store.getString(oSlot.key), isNotNull, reason: 'unfinished stays playable');
      expect(store.getString(tSlot.key), isNotNull, reason: "today's result is kept");
      final recent = jsonDecode(store.getString('game.recent')!) as List<dynamic>;
      expect(recent, isNot(contains(ySlot.key)));
    });

    test('a failed daily reopens as a fresh try of the same puzzle', () async {
      final app = testApp();
      final (slot, daily) = await app.dailyGame();
      failGame(daily);
      await app.games.save(slot, daily);
      final (_, again) = await app.dailyGame();
      expect(again.puzzle.id, daily.puzzle.id);
      expect(again.isActive, isTrue);
      expect(again.mistakes, 0);
    });

    test('a completed daily reopens as completed (no second completion)', () async {
      final app = testApp();
      final (slot, daily) = await app.dailyGame();
      solveGame(daily);
      await app.games.save(slot, daily);
      final (_, again) = await app.dailyGame();
      expect(again.status, GameStatus.completed);
    });
  });

  group('hint limit', () {
    Future<GameController> controllerFor(MemoryStore store) async {
      final app = testApp(store: store);
      final slot = GameSlot.level(Difficulty.easy);
      final s = await app.newGame(slot);
      return GameController(app: app, slot: slot, session: s);
    }

    test('free players get ${AppConfig.freeHintsPerGame} hints per puzzle', () async {
      final c = await controllerFor(MemoryStore());
      for (var i = 0; i < AppConfig.freeHintsPerGame; i++) {
        expect(c.requestHint(), HintRequestResult.shown);
        expect(c.requestHint(), HintRequestResult.shown, reason: 're-show is free');
        c.applyHint();
      }
      expect(c.session.hintsUsed, AppConfig.freeHintsPerGame);
      expect(c.hintsLeft, 0);
      expect(c.requestHint(), HintRequestResult.limitReached);
      expect(c.session.hintsUsed, AppConfig.freeHintsPerGame);
      c.dispose();
    });

    test('Premium players have unlimited hints', () async {
      final store = MemoryStore();
      await store.setString('premium.owned', 'true');
      final c = await controllerFor(store);
      expect(c.hintsUnlimited, isTrue);
      for (var i = 0; i < AppConfig.freeHintsPerGame + 3; i++) {
        expect(c.requestHint(), HintRequestResult.shown);
        c.applyHint();
      }
      expect(c.session.hintsUsed, AppConfig.freeHintsPerGame + 3);
      c.dispose();
    });
  });

  group('Premium purchase states', () {
    test('purchase grants Premium, completes it and survives a restart', () async {
      final store = MemoryStore();
      final iap = FakeIap();
      final p = PremiumService(store, iap: iap);
      await p.connect();
      expect(p.storeState, PremiumStoreState.ready);
      expect(await p.buy(), isTrue);
      iap.emit(PurchaseStatus.purchased);
      await settle();
      expect(p.isPremium, isTrue);
      expect(iap.completed, 1);
      final restarted = PremiumService(store, iap: FakeIap())..loadCached();
      expect(restarted.isPremium, isTrue);
    });

    test('pending payment shows pending and unlocks only when purchased', () async {
      final iap = FakeIap();
      final p = PremiumService(MemoryStore(), iap: iap);
      await p.connect();
      iap.emit(PurchaseStatus.pending);
      await settle();
      expect(p.isPending, isTrue);
      expect(p.isPremium, isFalse);
      iap.emit(PurchaseStatus.purchased);
      await settle();
      expect(p.isPending, isFalse);
      expect(p.isPremium, isTrue);
    });

    test('cancel and failed payment do not grant Premium', () async {
      final iap = FakeIap();
      final p = PremiumService(MemoryStore(), iap: iap);
      await p.connect();
      iap.emit(PurchaseStatus.canceled);
      await settle();
      expect(p.isPremium, isFalse);
      expect(p.lastError, isNull);
      iap.emit(PurchaseStatus.error);
      await settle();
      expect(p.isPremium, isFalse);
      expect(p.lastError, 'declined');
    });

    test('purchases of other products are ignored', () async {
      final iap = FakeIap();
      final p = PremiumService(MemoryStore(), iap: iap);
      await p.connect();
      iap.emit(PurchaseStatus.purchased, id: 'something_else');
      await settle();
      expect(p.isPremium, isFalse);
    });

    test('restore grants Premium; Android re-syncs silently on connect', () async {
      final iap = FakeIap();
      final p = PremiumService(MemoryStore(), iap: iap);
      await p.connect();
      expect(iap.restoreCalls, 1, reason: 'test platform is Android');
      await p.restore();
      iap.emit(PurchaseStatus.restored);
      await settle();
      expect(p.isPremium, isTrue);
    });

    test('store errors never crash: unavailable store, missing product, buy throws',
        () async {
      final off = PremiumService(MemoryStore(), iap: FakeIap(available: false));
      await off.connect();
      expect(off.storeState, PremiumStoreState.unavailable);
      expect(await off.buy(), isFalse);

      final noProduct = PremiumService(MemoryStore(), iap: FakeIap(product: false));
      await noProduct.connect();
      expect(noProduct.storeState, PremiumStoreState.unavailable);

      final iap = FakeIap()..throwOnBuy = true;
      final p = PremiumService(MemoryStore(), iap: iap);
      await p.connect();
      expect(await p.buy(), isFalse);
      expect(p.lastError, isNotNull);
    });
  });

  group('clock', () {
    testWidgets('a running game is checkpointed every 15 s', (tester) async {
      final store = MemoryStore();
      final app = testApp(store: store);
      final slot = GameSlot.level(Difficulty.easy);
      final s = GameSession(PuzzleService.generateWithFallback(7, Difficulty.easy));
      final c = GameController(app: app, slot: slot, session: s);
      expect(store.getString(slot.key), isNull);
      await tester.pump(const Duration(seconds: 16));
      expect(store.getString(slot.key), isNotNull);
      c.dispose();
    });
  });
}
