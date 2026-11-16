// Catalogue des composants Pdg* (DECISIONS_LOG D-12).
//
// Point d'entrée de développement, jamais inclus dans l'application :
//   flutter run -t lib/dev/catalog_main.dart
//
// Les textes de démonstration sont écrits en dur : ce fichier n'est pas livré.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/pandigo_theme.dart';
import '../core/widgets/pdg_widgets.dart';

void main() => runApp(const CatalogApp());

class CatalogApp extends StatefulWidget {
  const CatalogApp({super.key});

  @override
  State<CatalogApp> createState() => _CatalogAppState();
}

class _CatalogAppState extends State<CatalogApp> {
  ThemeMode _mode = ThemeMode.dark;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: PandigoTheme.light(),
      darkTheme: PandigoTheme.dark(),
      themeMode: _mode,
      locale: const Locale('fr'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      builder: (context, child) => DefaultTextStyle(
        style: context.pdgText.body,
        child: child ?? const SizedBox.shrink(),
      ),
      home: CatalogPage(mode: _mode, onMode: (m) => setState(() => _mode = m)),
    );
  }
}

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key, required this.mode, required this.onMode});

  final ThemeMode mode;
  final ValueChanged<ThemeMode> onMode;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  String _period = 'mois';
  String _type = 'depense';
  String _chip = 'tout';
  bool _alerts = true;
  final bool _bio = false;
  String _currency = 'XOF';
  int _tab = 0;
  int _step = 1;
  String _digits = '';
  String? _amountError;
  int _amountErrors = 0;
  int _pinLength = 4;
  String _pin = '';
  String? _pinError;
  int _pinErrors = 0;
  String _formCat = 'food';
  final Set<String> _preferred = {'food', 'transport'};
  String _budgetCat = 'leisure';

  // Quatre catégories de démonstration (DATA_MODEL.md §6).
  static const _demoCats = [
    (
      'food',
      'Alimentation',
      'Alim.',
      PdgCategoryIcon.food,
      PdgCategoryColor.orange,
    ),
    (
      'transport',
      'Transport',
      'Transport',
      PdgCategoryIcon.car,
      PdgCategoryColor.blue,
    ),
    (
      'leisure',
      'Loisirs',
      'Loisirs',
      PdgCategoryIcon.ticket,
      PdgCategoryColor.pink,
    ),
    (
      'housing',
      'Logement',
      'Logement',
      PdgCategoryIcon.home,
      PdgCategoryColor.brown,
    ),
  ];

  // Démonstration seulement : la vraie règle de saisie et le formatage des
  // montants arrivent aux étapes 3 et 5.
  static String _group(String digits) {
    final b = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) b.write('\u202F');
      b.write(digits[i]);
    }
    return b.toString();
  }

  void _onDigits(String d) => setState(() {
    _amountError = null;
    if (_digits.isEmpty && d.startsWith('0')) return;
    _digits = (_digits + d);
    if (_digits.length > 9) _digits = _digits.substring(0, 9);
  });

  void _onPinDigit(String d) => setState(() {
    if (_pin.length >= _pinLength) return;
    _pinError = null;
    _pin += d;
    if (_pin.length == _pinLength) {
      final ok = _pin == '1234' || _pin == '123456';
      _pin = '';
      if (!ok) {
        _pinError = 'Code incorrect · 4 essais restants';
        _pinErrors++;
      }
    }
  });
  bool _loading = false;
  final _name = TextEditingController();
  String? _nameError;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.pdg;
    final t = context.pdgText;
    return PdgScaffold(
      withTabBar: true,
      overlay: PdgTabBar(
        semanticLabel: 'Navigation principale',
        addLabel: 'Ajouter une transaction',
        currentIndex: _tab,
        onSelected: (i) => setState(() => _tab = i),
        onAdd: () => _openSheet(context),
        tabs: const [
          PdgTab(icon: PdgUiIcon.home, label: 'Accueil'),
          PdgTab(icon: PdgUiIcon.list, label: 'Historique'),
          PdgTab(icon: PdgUiIcon.pieChart, label: 'Budgets'),
          PdgTab(icon: PdgUiIcon.barChart, label: 'Statistiques'),
        ],
      ),
      children: [
        PdgLargeTitle(
          eyebrow: 'Design system',
          title: 'Catalogue',
          trailing: PdgIconButton(
            icon: PdgUiIcon.settings,
            semanticLabel: 'Paramètres',
            iconColor: c.text2,
            onPressed: () {},
          ),
        ),
        PdgSegmented<ThemeMode>(
          semanticLabel: 'Thème',
          segments: const [
            PdgSegment(value: ThemeMode.dark, label: 'Sombre'),
            PdgSegment(value: ThemeMode.light, label: 'Clair'),
          ],
          selected: widget.mode,
          onChanged: widget.onMode,
        ),

        _section(t, 'Boutons'),
        PdgButton(label: 'Enregistrer', onPressed: () {}),
        PdgButton(label: 'Modifier', icon: PdgUiIcon.pencil, onPressed: () {}),
        PdgButton(
          label: 'Annuler',
          variant: PdgButtonVariant.secondary,
          onPressed: () {},
        ),
        PdgButton(
          label: 'Passer',
          variant: PdgButtonVariant.text,
          onPressed: () {},
        ),
        PdgButton(label: 'Réessayer', height: 48, onPressed: () {}),
        const PdgButton(label: 'Désactivé', onPressed: null),
        PdgButton(
          label: 'Chargement',
          loading: _loading,
          onPressed: () async {
            setState(() => _loading = true);
            await Future<void>.delayed(const Duration(seconds: 2));
            if (mounted) setState(() => _loading = false);
          },
        ),

        _section(t, 'Boutons icône'),
        Row(
          children: [
            PdgIconButton(
              icon: PdgUiIcon.chevronLeft,
              semanticLabel: 'Retour',
              onPressed: () {},
            ),
            const SizedBox(width: 12),
            PdgIconButton(
              icon: PdgUiIcon.search,
              semanticLabel: 'Rechercher',
              iconColor: c.text2,
              onPressed: () {},
            ),
            const SizedBox(width: 12),
            PdgIconButton(
              icon: PdgUiIcon.plus,
              semanticLabel: 'Nouveau budget',
              primary: true,
              onPressed: () {},
            ),
            const SizedBox(width: 12),
            const PdgIconButton(
              icon: PdgUiIcon.close,
              semanticLabel: 'Fermer',
              iconSize: 18,
              onPressed: null,
            ),
          ],
        ),

        _section(t, 'Sélecteurs segmentés'),
        PdgSegmented<String>(
          semanticLabel: 'Période',
          segments: const [
            PdgSegment(value: 'semaine', label: 'Semaine'),
            PdgSegment(value: 'mois', label: 'Mois'),
          ],
          selected: _period,
          onChanged: (v) => setState(() => _period = v),
        ),
        PdgSegmented<String>(
          semanticLabel: 'Type',
          segments: const [
            PdgSegment(value: 'depense', label: 'Dépense'),
            PdgSegment(value: 'revenu', label: 'Revenu'),
          ],
          selected: _type,
          onChanged: (v) => setState(() => _type = v),
        ),

        _section(t, 'Puces'),
        Wrap(
          spacing: 8,
          children: [
            for (final (id, label) in [
              ('tout', 'Tout'),
              ('depenses', 'Dépenses'),
              ('revenus', 'Revenus'),
            ])
              PdgChip(
                label: label,
                selected: _chip == id,
                onPressed: () => setState(() => _chip = id),
              ),
            PdgChip(
              label: 'Toutes',
              leading: PdgIcon.category(
                PdgCategoryIcon.grid,
                size: 16,
                color: c.accent,
              ),
              onPressed: () {},
            ),
          ],
        ),

        _section(t, 'Cartes'),
        PdgCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Carte', style: t.titleMedium),
              const SizedBox(height: 4),
              Text('Surface, rayon 16, ombre en clair.', style: t.subtle),
            ],
          ),
        ),

        _section(t, 'Champs texte'),
        const PdgTextField(
          hint: 'Description (facultatif)',
          semanticLabel: 'Description',
        ),
        PdgTextField(
          label: 'Nom',
          hint: 'Ex. Tontine, Abonnement, Location',
          large: true,
          maxLength: 24,
          controller: _name,
          errorText: _nameError,
          onChanged: (v) => setState(
            () => _nameError = v.trim().isEmpty && v.isNotEmpty
                ? 'Le nom ne peut pas être vide.'
                : (v.length >= 24 ? '24 caractères au maximum.' : null),
          ),
        ),
        const PdgTextField(
          hint: 'Champ en erreur',
          semanticLabel: 'Montant',
          errorText: 'Saisissez un montant.',
        ),
        const PdgTextField(hint: 'Variante remplie', filled: true, height: 46),

        _section(t, 'Interrupteurs et réglages'),
        Row(
          children: [
            PdgSwitch(
              value: _alerts,
              semanticLabel: 'Alertes',
              onChanged: (v) => setState(() => _alerts = v),
            ),
            const SizedBox(width: 16),
            const PdgSwitch(value: true, onChanged: null),
          ],
        ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              PdgSettingsRow.toggle(
                label: 'Alertes de budget',
                subtitle: 'À 80 % et au dépassement',
                value: _alerts,
                onChanged: (v) => setState(() => _alerts = v),
              ),
              PdgSettingsRow(label: 'Modifier le code', onPressed: () {}),
              PdgSettingsRow.toggle(
                label: 'Empreinte digitale',
                subtitle: 'Code d’accès requis',
                value: _bio,
                onChanged: null,
              ),
              PdgSettingsRow(
                label: 'Verrouillage automatique',
                subtitle: 'Quand vous quittez Pandigo',
                value: 'Immédiat',
                divider: false,
                onPressed: () {},
              ),
            ],
          ),
        ),

        _section(t, 'Liste radio'),
        PdgRadioList<String>(
          semanticLabel: 'Devise',
          selected: _currency,
          onChanged: (v) => setState(() => _currency = v),
          options: const [
            PdgRadioOption(
              value: 'XOF',
              label: 'Franc CFA (FCFA)',
              subtitle: 'XOF · Afrique de l’Ouest',
            ),
            PdgRadioOption(value: 'EUR', label: 'Euro', subtitle: 'EUR'),
            PdgRadioOption(
              value: 'USD',
              label: 'Dollar américain',
              subtitle: 'USD',
            ),
          ],
        ),

        _section(t, 'Indicateur de chargement'),
        const Row(children: [PdgSpinner(), SizedBox(width: 16)]),

        _section(t, 'Feuille du bas et toasts'),
        PdgButton(
          label: 'Ouvrir une feuille',
          variant: PdgButtonVariant.secondary,
          onPressed: () => _openSheet(context),
        ),
        Wrap(
          spacing: 8,
          children: [
            PdgChip(
              label: 'Toast ok',
              onPressed: () =>
                  PdgToast.show(context, 'Transaction enregistrée'),
            ),
            PdgChip(
              label: 'Toast alerte',
              onPressed: () => PdgToast.show(
                context,
                'Alimentation : 82 % du budget',
                tone: PdgToastTone.warn,
              ),
            ),
            PdgChip(
              label: 'Toast dépassement',
              onPressed: () => PdgToast.show(
                context,
                'Loisirs : budget dépassé',
                tone: PdgToastTone.over,
              ),
            ),
          ],
        ),
        const PdgToastCard(message: 'Toast statique (aperçu)'),

        _section(t, 'Progression à étapes'),
        PdgStepProgress(current: _step, semanticLabel: 'Configuration'),
        PdgButton(
          label: 'Étape suivante',
          variant: PdgButtonVariant.text,
          onPressed: () => setState(() => _step = _step % 3 + 1),
        ),

        _section(t, 'États vide et erreur'),
        PdgEmptyState(
          icon: PdgUiIcon.list,
          title: 'Votre historique est vide',
          body:
              'Chaque dépense et chaque revenu que vous ajoutez est conservé ici, sans limite de durée.',
          actionLabel: 'Ajouter une transaction',
          onAction: () {},
        ),
        PdgEmptyState(
          compact: true,
          icon: PdgUiIcon.plus,
          title: 'Aucune catégorie personnalisée',
          body: 'Créez vos propres catégories : Tontine, Abonnement, Location…',
          actionLabel: 'Créer une catégorie',
          onAction: () {},
        ),
        PdgErrorState(
          title: 'Impossible de charger vos données',
          body:
              'Vos transactions sont intactes sur l’appareil. Réessayez dans un instant.',
          retryLabel: 'Réessayer',
          onRetry: () {},
        ),

        _section(t, 'Saisie du montant'),
        PdgAmountDisplay(
          amount: _digits.isEmpty ? '0' : _group(_digits),
          currency: 'FCFA',
          empty: _digits.isEmpty,
          hint: _amountError,
          error: _amountError != null,
          errorCount: _amountErrors,
        ),
        PdgAmountKeypad(
          onDigits: _onDigits,
          onBackspace: () => setState(() {
            if (_digits.isNotEmpty) {
              _digits = _digits.substring(0, _digits.length - 1);
            }
          }),
        ),
        PdgButton(
          label: 'Enregistrer la dépense',
          onPressed: () => setState(() {
            if (_digits.isEmpty) {
              _amountError = 'Saisissez un montant.';
              _amountErrors++;
            }
          }),
        ),

        _section(t, 'Code d’accès (1234 ou 123456)'),
        PdgSegmented<int>(
          semanticLabel: 'Longueur du code',
          segments: const [
            PdgSegment(value: 4, label: '4 chiffres'),
            PdgSegment(value: 6, label: '6 chiffres'),
          ],
          selected: _pinLength,
          onChanged: (v) => setState(() {
            _pinLength = v;
            _pin = '';
            _pinError = null;
          }),
        ),
        Center(
          child: PdgPinDots(
            length: _pinLength,
            filled: _pin.length,
            error: _pinError != null,
            errorCount: _pinErrors,
            semanticLabel: 'Code d’accès',
          ),
        ),
        SizedBox(
          height: 18,
          child: Text(
            _pinError ?? '',
            textAlign: TextAlign.center,
            style: t.text(PdgTextSize.s13, color: c.statusOverText),
          ),
        ),
        Center(
          child: PdgPinPad(
            onDigit: _onPinDigit,
            onBackspace: () => setState(() {
              if (_pin.isNotEmpty) _pin = _pin.substring(0, _pin.length - 1);
            }),
            biometric: PdgPinBiometric(
              icon: PdgUiIcon.fingerprint,
              label: 'Déverrouiller avec l’empreinte',
              onPressed: () {},
            ),
          ),
        ),

        _section(t, 'Tuiles de catégorie (formulaire)'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              for (final (id, _, short, icon, color) in _demoCats) ...[
                PdgCategoryTile(
                  width: PdgSize.categoryTile.width,
                  icon: icon,
                  color: c.category(color),
                  label: short,
                  selected: _formCat == id,
                  onPressed: () => setState(() => _formCat = id),
                ),
                const SizedBox(width: 8),
              ],
              PdgDashedTile(
                width: PdgSize.categoryTile.width,
                label: 'Toutes',
                categoryIcon: PdgCategoryIcon.grid,
                onPressed: () {},
              ),
            ],
          ),
        ),

        _section(t, 'Tuiles de catégorie (budget, sélecteur)'),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 74 / 76,
          children: [
            for (final (id, _, short, icon, color) in _demoCats)
              PdgCategoryTile(
                variant: PdgCategoryTileVariant.budget,
                icon: icon,
                color: c.category(color),
                label: short,
                selected: _formCat == id,
                unavailable: id == 'housing',
                note: id == 'housing' ? 'déjà suivi' : null,
                onPressed: () => setState(() => _formCat = id),
              ),
            for (final (id, _, short, icon, color) in _demoCats.take(3))
              PdgCategoryTile(
                variant: PdgCategoryTileVariant.picker,
                icon: icon,
                color: c.category(color),
                label: short,
                selected: _formCat == id,
                background: c.surface2,
                onPressed: () => setState(() => _formCat = id),
              ),
            PdgDashedTile(
              height: 78,
              label: 'Nouvelle',
              uiIcon: PdgUiIcon.plus,
              emphasized: true,
              onPressed: () {},
            ),
          ],
        ),

        _section(t, 'Tuiles favorites (configuration)'),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 110 / 86,
          children: [
            for (final (id, label, _, icon, color) in _demoCats.take(3))
              PdgCategoryTile(
                variant: PdgCategoryTileVariant.preference,
                icon: icon,
                color: c.category(color),
                label: label,
                selected: _preferred.contains(id),
                onPressed: () => setState(
                  () => _preferred.contains(id)
                      ? _preferred.remove(id)
                      : _preferred.add(id),
                ),
              ),
          ],
        ),

        _section(t, 'Puces de catégorie'),
        Wrap(
          spacing: 8,
          children: [
            for (final (id, label, _, icon, color) in _demoCats)
              PdgCategoryChip(
                icon: icon,
                color: c.category(color),
                label: label,
                selected: _budgetCat == id,
                onPressed: () => setState(() => _budgetCat = id),
              ),
          ],
        ),

        _section(t, 'Historique'),
        const PdgDayHeader(
          label: 'Aujourd’hui · sam. 14 nov.',
          net: '−12 500',
          netPositive: false,
        ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              PdgTransactionRow(
                divider: false,
                icon: PdgCategoryIcon.food,
                color: c.category(PdgCategoryColor.orange),
                title: 'Marché Dantokpa',
                subtitle: 'Alimentation · 09:40',
                amount: '−8 500',
                isIncome: false,
                onPressed: () {},
              ),
              PdgTransactionRow(
                icon: PdgCategoryIcon.car,
                color: c.category(PdgCategoryColor.blue),
                title: 'Taxi-moto',
                subtitle: 'Transport · 08:20',
                amount: '−4 000',
                isIncome: false,
                onPressed: () {},
              ),
            ],
          ),
        ),
        const PdgDayHeader(
          label: 'Hier · ven. 13 nov.',
          net: '+30 000',
          netPositive: true,
        ),
        PdgCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              PdgTransactionRow(
                divider: false,
                icon: PdgCategoryIcon.briefcase,
                color: c.category(PdgCategoryColor.green),
                title: 'Salaire de novembre',
                subtitle: 'Salaire · 18:05',
                amount: '+30 000',
                isIncome: true,
                onPressed: () {},
              ),
              PdgTransactionRow(
                icon: PdgCategoryIcon.other,
                color: c.text4,
                title: 'Ancienne catégorie',
                subtitle: 'Tontine (archivée) · 12:00',
                amount: '−2 000',
                isIncome: false,
                onPressed: () {},
              ),
            ],
          ),
        ),

        _section(t, 'Squelette de chargement'),
        Semantics(
          label: 'Chargement',
          child: const PdgCard(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PdgSkeleton(width: 110, height: 10, radius: 5),
                SizedBox(height: 10),
                PdgSkeleton(width: 190, height: 34),
                SizedBox(height: 10),
                PdgSkeleton(width: 150, height: 10, radius: 5),
                SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: PdgSkeleton(height: 64)),
                    SizedBox(width: 10),
                    Expanded(child: PdgSkeleton(height: 64)),
                  ],
                ),
                SizedBox(height: 14),
                Row(
                  children: [
                    PdgSkeleton(width: 38, height: 38, radius: 11),
                    SizedBox(width: 12),
                    Expanded(child: PdgSkeleton(height: 12, radius: 6)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openSheet(BuildContext context) {
    showPdgSheet<void>(
      context,
      builder: (context) => PdgSheet(
        title: 'Nouvelle transaction',
        children: [
          Text(
            'Choisissez comment saisir la transaction.',
            style: context.pdgText.subtle,
          ),
          PdgButton(
            label: 'Saisie manuelle',
            icon: PdgUiIcon.keyboard,
            onPressed: () => Navigator.of(context).pop(),
          ),
          PdgButton(
            label: 'Annuler',
            variant: PdgButtonVariant.text,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _section(PdgTextStyles t, String title) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(title.toUpperCase(), style: t.overline),
  );
}
