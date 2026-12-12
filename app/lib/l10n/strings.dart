import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:sudoku_core/sudoku_core.dart';

import '../app/config.dart';

/// Turkish and English UI strings. Hand-written (no code generation) to keep
/// the build simple; every user-facing string in the app comes from here.
class S {
  S(this.locale) : _tr = locale.languageCode == 'tr';

  final Locale locale;
  final bool _tr;

  static const supportedLocales = [Locale('tr'), Locale('en')];

  static S of(BuildContext context) =>
      Localizations.of<S>(context, S) ?? S(const Locale('en'));

  String _t(String tr, String en) => _tr ? tr : en;

  // ------------------------------------------------------------------ menu
  String get newGame => _t('Yeni oyun', 'New game');
  String get continueGame => _t('Kaldığın yerden devam et', 'Continue');
  String get daily => _t('Günlük Sudoku', 'Daily Sudoku');
  String get statistics => _t('İstatistikler', 'Statistics');
  String get settings => _t('Ayarlar', 'Settings');
  String get premium => _t('Premium', 'Premium');
  String get chooseDifficulty => _t('Zorluk seç', 'Choose difficulty');
  String get generating => _t('Bulmaca hazırlanıyor…', 'Preparing puzzle…');
  String get generationFailed =>
      _t('Bulmaca oluşturulamadı. Tekrar deneyin.', 'Could not create a puzzle. Please try again.');
  String dailyFor(String date) => _t('Bugünün bulmacası · $date', "Today's puzzle · $date");
  String get dailyDone => _t('Bugünkü bulmaca tamamlandı', "Today's puzzle is complete");
  String get boardLabel => _t('Sudoku tahtası', 'Sudoku board');
  String get tagline => _t('Sakin, net, klasik.', 'Calm, clear, classic.');

  String difficulty(Difficulty d) => switch (d) {
        Difficulty.beginner => _t('Başlangıç', 'Beginner'),
        Difficulty.easy => _t('Kolay', 'Easy'),
        Difficulty.medium => _t('Orta', 'Medium'),
        Difficulty.hard => _t('Zor', 'Hard'),
        Difficulty.expert => _t('Uzman', 'Expert'),
        Difficulty.master => _t('Usta', 'Master'),
      };

  // ------------------------------------------------------------------ game
  String get mistakes => _t('Hata', 'Mistakes');
  String get hints => _t('İpucu', 'Hints');
  String get undo => _t('Geri al', 'Undo');
  String get redo => _t('Yinele', 'Redo');
  String get erase => _t('Sil', 'Erase');
  String get notes => _t('Not', 'Notes');
  String get autoNotes => _t('Oto not', 'Auto notes');
  String get hint => _t('İpucu', 'Hint');
  String get pause => _t('Duraklat', 'Pause');
  String get resume => _t('Devam et', 'Resume');
  String get paused => _t('Duraklatıldı', 'Paused');
  String get apply => _t('Uygula', 'Apply');
  String get close => _t('Kapat', 'Close');
  String get on => _t('Açık', 'On');
  String get off => _t('Kapalı', 'Off');
  String get confirmNewGame => _t(
      'Bu zorlukta devam eden oyun silinecek. Yeni oyun başlatılsın mı?',
      'The game in progress at this level will be discarded. Start a new game?');
  String get start => _t('Başlat', 'Start');
  String get cancel => _t('Vazgeç', 'Cancel');
  String get hintLimitTitle => _t('İpucu hakkı doldu', 'Out of hints');
  String hintLimitBody(int n) => _t(
      'Ücretsiz sürümde her bulmacada $n ipucu kullanılabilir. Premium ile sınırsız ipucu.',
      'The free version allows $n hints per puzzle. Premium gives unlimited hints.');
  String get seePremium => _t('Premium’u gör', 'See Premium');
  String mistakesOf(int n, int? limit) => limit == null ? '$n' : '$n/$limit';

  // ------------------------------------------------------------ completion
  String get solved => _t('Tebrikler!', 'Well done!');
  String get solvedSub => _t('Bulmacayı tamamladınız.', 'You solved the puzzle.');
  String get failed => _t('Oyun bitti', 'Game over');
  String get failedSub =>
      _t('Hata sınırına ulaşıldı.', 'You reached the mistake limit.');
  String get time => _t('Süre', 'Time');
  String get bestTime => _t('En iyi süre', 'Best time');
  String get newRecord => _t('Yeni rekor', 'New record');
  String get playAgain => _t('Yeni oyun', 'New game');
  String get retry => _t('Aynı bulmacayı tekrar dene', 'Retry this puzzle');
  String get home => _t('Ana menü', 'Home');

  // ----------------------------------------------------------------- stats
  String get played => _t('Oynanan', 'Played');
  String get completed => _t('Tamamlanan', 'Completed');
  String get average => _t('Ortalama', 'Average');
  String get winRate => _t('Başarı', 'Win rate');
  String get dailyStreak => _t('Günlük seri', 'Daily streak');
  String get bestStreak => _t('En iyi seri', 'Best streak');
  String get days => _t('gün', 'days');
  String get allLevels => _t('Tüm seviyeler', 'All levels');
  String get noData => _t('—', '—');
  String get resetStats => _t('İstatistikleri sıfırla', 'Reset statistics');
  String get resetStatsConfirm => _t(
      'Tüm istatistikler kalıcı olarak silinecek.',
      'All statistics will be permanently deleted.');
  String get reset => _t('Sıfırla', 'Reset');

  // -------------------------------------------------------------- settings
  String get appearance => _t('Görünüm', 'Appearance');
  String get theme => _t('Tema', 'Theme');
  String get themeSystem => _t('Sistem', 'System');
  String get themeLight => _t('Açık', 'Light');
  String get themeDark => _t('Koyu', 'Dark');
  String get language => _t('Dil', 'Language');
  String get languageSystem => _t('Sistem', 'System');
  String get gameplay => _t('Oyun', 'Gameplay');
  String get mistakeCheck => _t('Yanlış giriş kontrolü', 'Mistake checking');
  String get mistakeCheckSub => _t(
      'Yanlış rakamları işaretler ve sayar. Yeni oyunlarda geçerli.',
      'Marks and counts wrong digits. Applies to new games.');
  String get mistakeLimit => _t('3 hata sınırı', '3-mistake limit');
  String get mistakeLimitSub => _t('3 hatada oyun biter. Yeni oyunlarda geçerli.',
      'The game ends after 3 mistakes. Applies to new games.');
  String get autoRemoveNotes =>
      _t('Notları otomatik temizle', 'Auto-remove notes');
  String get autoRemoveNotesSub => _t(
      'Rakam girildiğinde aynı satır, sütun ve kutudaki notlardan silinir.',
      'Placing a digit removes it from notes in its row, column and box.');
  String get highlightRelated =>
      _t('Satır, sütun ve kutuyu vurgula', 'Highlight row, column and box');
  String get highlightSame => _t('Aynı rakamları vurgula', 'Highlight same digits');
  String get showTimer => _t('Zamanlayıcıyı göster', 'Show timer');

  // --------------------------------------------------------------- premium
  String get premiumTitle => '${AppConfig.appName} Premium';
  String get premiumSub =>
      _t('Tek seferlik satın alma. Abonelik yok.', 'One-time purchase. No subscription.');
  String get premiumBenefitHints => _t('Sınırsız ipucu', 'Unlimited hints');
  String get premiumBenefitSupport =>
      _t('Bağımsız geliştirmeyi destekleyin', 'Support independent development');
  String get premiumBenefitFuture =>
      _t('Gelecek Premium özellikleri dahil', 'Future Premium features included');
  String buyFor(String price) => _t('$price ile satın al', 'Buy for $price');
  String get buy => _t('Satın al', 'Buy');
  String get restore => _t('Satın alımları geri yükle', 'Restore purchases');
  String get premiumOwned => _t('Premium etkin. Teşekkürler!', 'Premium is active. Thank you!');
  String get storeUnavailable =>
      _t('Mağaza şu anda kullanılamıyor.', 'The store is not available right now.');
  String get purchaseFailed => _t('Satın alma tamamlanamadı.', 'The purchase could not be completed.');
  String get purchasePending => _t(
      'Ödemen bekleniyor. Onaylandığında Premium otomatik açılır.',
      'Your payment is pending. Premium unlocks automatically once it is approved.');
  String get restoreDone => _t('Geri yükleme isteği gönderildi.', 'Restore requested.');

  // ------------------------------------------------------------ techniques
  String technique(Technique t) => switch (t) {
        Technique.fullHouse => _t('Son boş hücre', 'Full house'),
        Technique.nakedSingle => _t('Tek aday', 'Naked single'),
        Technique.hiddenSingle => _t('Gizli tek', 'Hidden single'),
        Technique.lockedPointing =>
          _t('Kilitli aday (işaret eden)', 'Locked candidates (pointing)'),
        Technique.lockedClaiming =>
          _t('Kilitli aday (sahiplenen)', 'Locked candidates (claiming)'),
        Technique.nakedPair => _t('Açık ikili', 'Naked pair'),
        Technique.hiddenPair => _t('Gizli ikili', 'Hidden pair'),
        Technique.nakedTriple => _t('Açık üçlü', 'Naked triple'),
        Technique.xWing => 'X-Wing',
        Technique.hiddenTriple => _t('Gizli üçlü', 'Hidden triple'),
        Technique.nakedQuad => _t('Açık dörtlü', 'Naked quad'),
        Technique.hiddenQuad => _t('Gizli dörtlü', 'Hidden quad'),
        Technique.skyscraper => _t('Gökdelen', 'Skyscraper'),
        Technique.twoStringKite => _t('İki ipli uçurtma', '2-String Kite'),
        Technique.xyWing => 'XY-Wing',
        Technique.swordfish => 'Swordfish',
        Technique.xyzWing => 'XYZ-Wing',
        Technique.jellyfish => 'Jellyfish',
      };

  String cell(int c) {
    final r = c ~/ 9 + 1;
    final k = c % 9 + 1;
    return _t('$r. satır $k. sütun', 'R${r}C$k');
  }

  String unit(int u) {
    if (u < 9) return _t('${u + 1}. satır', 'row ${u + 1}');
    if (u < 18) return _t('${u - 8}. sütun', 'column ${u - 8}');
    return _t('${u - 17}. kutu', 'box ${u - 17}');
  }

  String hintTitle(Hint h) => switch (h.kind) {
        HintKind.incorrectEntry => _t('Yanlış rakam', 'Wrong digit'),
        HintKind.incorrectNotes => _t('Eksik not', 'Notes need a fix'),
        HintKind.reveal => _t('Hücre açıldı', 'Revealed cell'),
        _ => technique(h.technique!),
      };

  /// Short, localized explanation built from the hint's structured fields.
  String hintBody(Hint h, List<int> values) {
    switch (h.kind) {
      case HintKind.incorrectEntry:
        final v = values[h.cell];
        return _t('${cell(h.cell)} hücresindeki $v doğru değil. Önce onu silin.',
            'The $v in ${cell(h.cell)} is not correct. Remove it first.');
      case HintKind.incorrectNotes:
        return _t(
            '${cell(h.cell)} hücresinin notlarında oraya gelmesi gereken rakam yok. Notları temizleyip yeniden yazın.',
            'The notes in ${cell(h.cell)} are missing the digit that belongs there. Clear and redo them.');
      case HintKind.reveal:
        return _t(
            'Standart tekniklerle bir sonraki adım bulunamadı. ${cell(h.cell)} = ${h.digit}.',
            'No standard technique finds the next step here. ${cell(h.cell)} = ${h.digit}.');
      case HintKind.placement:
        final d = h.digit!;
        final u = h.unit;
        switch (h.technique!) {
          case Technique.fullHouse:
            return _t(
                '${u == null ? 'Bu birimde' : '${unit(u)} içinde'} tek boş hücre ${cell(h.cell)}. Buraya $d gelir.',
                '${cell(h.cell)} is the last empty cell in ${u == null ? 'its unit' : unit(u)}, so it is $d.');
          case Technique.nakedSingle:
            return _t(
                '${cell(h.cell)} için $d dışındaki bütün rakamlar aynı satır, sütun veya kutuda zaten var.',
                'Every digit except $d already appears in the row, column or box of ${cell(h.cell)}.');
          default:
            return _t(
                '${u == null ? 'Bu birimde' : '${unit(u)} içinde'} $d yalnızca ${cell(h.cell)} hücresine girebilir.',
                'In ${u == null ? 'this unit' : unit(u)}, $d fits only in ${cell(h.cell)}.');
        }
      case HintKind.elimination:
        final digits = (h.eliminations.map((e) => e.digit).toSet().toList()..sort()).join(', ');
        final cells = (h.eliminations.map((e) => e.cell).toSet().toList()..sort())
            .map(cell)
            .join(_t('; ', ', '));
        final lead = h.leadsTo;
        final tail = lead == null
            ? ''
            : _t(' Bu sayede ${cell(lead.cell)} hücresine ${lead.digit} yazılabilir.',
                ' This lets you place ${lead.digit} in ${cell(lead.cell)}.');
        return _t(
            '${technique(h.technique!)}: vurgulanan hücrelerin oluşturduğu desen nedeniyle $digits adayı şu hücrelerden elenebilir: $cells.$tail',
            '${technique(h.technique!)}: the highlighted pattern rules out $digits in $cells.$tail');
    }
  }
}

class SDelegate extends LocalizationsDelegate<S> {
  const SDelegate();

  @override
  bool isSupported(Locale locale) =>
      S.supportedLocales.any((l) => l.languageCode == locale.languageCode);

  @override
  Future<S> load(Locale locale) => SynchronousFuture<S>(S(locale));

  @override
  bool shouldReload(SDelegate old) => false;
}
