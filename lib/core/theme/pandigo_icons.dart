// GÉNÉRÉ par tool/extract_icons.dart depuis design/canvas/.
// Ne pas modifier à la main.

/// Icônes de catégorie (`CatIcon.dc.html`), dans l'ordre du canevas.
///
/// La base stocke `name` ; [grid] est l'icône d'interface « grille ».
enum PdgCategoryIcon {
  food,
  car,
  ticket,
  bolt,
  bag,
  health,
  phone,
  briefcase,
  laptop,
  other,
  home,
  book,
  store,
  trend,
  users,
  dumbbell,
  plane,
  gift,
  coffee,
  paw,
  wrench,
  music,
  grid;

  String get asset => 'assets/icons/category/$name.svg';
}

/// Icônes d'interface du prototype (`Prototype.dc.html`).
enum PdgUiIcon {
  mic('mic'),
  check('check'),
  keyboard('keyboard'),
  chevronLeft('chevron_left'),
  backspace('backspace'),
  faceId('face_id'),
  fingerprint('fingerprint'),
  settings('settings'),
  databaseError('database_error'),
  bell('bell'),
  arrowDownRight('arrow_down_right'),
  arrowUpLeft('arrow_up_left'),
  chevronRight('chevron_right'),
  download('download'),
  search('search'),
  list('list'),
  pencil('pencil'),
  plus('plus'),
  close('close'),
  shield('shield'),
  smartphoneBlank('smartphone_blank'),
  lockCompact('lock_compact'),
  rotateCcw('rotate_ccw'),
  trash('trash'),
  upload('upload'),
  alertTriangle('alert_triangle'),
  stop('stop'),
  alertCircle('alert_circle'),
  lock('lock'),
  smartphone('smartphone'),
  info('info'),
  archive('archive'),
  home('home'),
  pieChart('pie_chart'),
  barChart('bar_chart'),
  unlock('unlock');

  const PdgUiIcon(this.file);

  final String file;

  String get asset => 'assets/icons/ui/$file.svg';
}
