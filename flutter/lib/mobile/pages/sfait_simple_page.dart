// SFAIT : interface Android de l'edition Client (connexions entrantes
// uniquement). Un parcours de prise en main illustre, puis un ecran par etape
// du partage d'ecran, aux couleurs de la charte SFAIT.
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../common.dart';
import '../../consts.dart';
import '../../models/platform_model.dart';
import '../../models/server_model.dart';

// v3 : nouvelle interface (les telephones deja configures revoient le parcours).
const _kOnboardingDone = 'sfait-onboarding-v3';
const _supportPhone = '0750004818';
const _supportPhoneDisplay = '07 50 00 48 18';
const _supportMail = 'hello@sfait.fr';
const _privacyUrl =
    'https://www.sfait.fr/legal/app/privacy/sfait-remote-assistant-mobile';
const _termsUrl = 'https://www.sfait.fr/legal/cgu';
const _assets = 'assets/sfait';

// Charte SFAIT
const _sapphire = Color(0xFF1E1EE2);
const _navy = Color(0xFF0C0C3D);
const _green = Color(0xFF21D859);
const _circuit = Color(0xFF2799FF);
const _cloud = Color(0xFFA1D0FF);
const _sky = Color(0xFFD7ECFF);
const _ice = Color(0xFFE8F5FF);
const _surface = Color(0xFFF5F5F5);
const _muted = Color(0xFF52525B);
const _line = Color(0xFFD4D4D8);
const _hairline = Color(0xFFE5E7EB);
const _ruby = Color(0xFFE53C38);
const _rubyText = Color(0xFFA04444);
const _rubyTint = Color(0xFFFFF2F1);
const _violet = Color(0xFF27165B);

const _sans = 'Poppins';
const _tech = 'ChakraPetch';

/// L'interface simplifiee remplace l'app RustDesk complete sur Android
/// pour l'edition Client.
bool get useSfaitSimpleUi => isAndroid && bind.isIncomingOnly();

TextStyle _ts(double size,
        {FontWeight weight = FontWeight.w400,
        Color color = _navy,
        double height = 1.5,
        double spacing = 0,
        String family = _sans}) =>
    TextStyle(
        fontFamily: family,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: spacing);

ThemeData _theme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: _sans,
    colorScheme: ColorScheme.fromSeed(
        seedColor: _sapphire, primary: _sapphire, brightness: Brightness.light),
    scaffoldBackgroundColor: _surface,
  );
  return base.copyWith(
    textTheme: base.textTheme
        .apply(bodyColor: _navy, displayColor: _navy, fontFamily: _sans),
  );
}

/// Theme SFAIT + taille de texte plafonnee (les grands textes systeme
/// restent lisibles sans casser les ecrans).
Widget _styled(Widget child) => Theme(
      data: _theme(),
      child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.3, child: child),
    );

Future<T?> _push<T>(BuildContext context, Widget page) =>
    Navigator.of(context)
        .push<T>(MaterialPageRoute<T>(builder: (_) => _styled(page)));

/// Couleurs des barres systeme : [statusLight] = icones claires (fond fonce).
Widget _sysUi(
        {required bool statusLight,
        required Color nav,
        required bool navLight,
        required Widget child}) =>
    AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness:
            statusLight ? Brightness.light : Brightness.dark,
        statusBarBrightness: statusLight ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: nav,
        systemNavigationBarIconBrightness:
            navLight ? Brightness.light : Brightness.dark,
      ),
      child: child,
    );

// ---------------------------------------------------------------------------
// Actions

Future<void> _callSupport() async {
  final uri = Uri(scheme: 'tel', path: _supportPhone);
  try {
    if (!await launchUrl(uri)) showToast(_supportPhoneDisplay);
  } catch (_) {
    showToast(_supportPhoneDisplay);
  }
}

Future<void> _writeSupport() async {
  final uri = Uri.parse(
      'mailto:$_supportMail?subject=${Uri.encodeComponent('SFAIT Remote Assistant')}');
  try {
    if (!await launchUrl(uri)) showToast(_supportMail);
  } catch (_) {
    showToast(_supportMail);
  }
}

Future<void> _openUrl(String url) async {
  try {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  } catch (_) {}
}

void _replayTutorial(BuildContext context) {
  _push(context,
      Builder(builder: (ctx) => _Onboarding(onDone: () => Navigator.of(ctx).pop())));
}

Future<void> _newCode() async {
  await bind.mainUpdateTemporaryPassword();
  for (final ms in [300, 1200]) {
    await Future.delayed(Duration(milliseconds: ms));
    await gFFI.serverModel.updatePasswordModel();
  }
}

bool _licensesRegistered = false;

void _registerLicenses() {
  if (_licensesRegistered) return;
  _licensesRegistered = true;
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Poppins (police)'],
        await rootBundle.loadString('$_assets/OFL-Poppins.txt'));
    yield LicenseEntryWithLineBreaks(['Chakra Petch (police)'],
        await rootBundle.loadString('$_assets/OFL-ChakraPetch.txt'));
    yield const LicenseEntryWithLineBreaks([
      'RustDesk'
    ], 'SFAIT Remote Assistant est basée sur RustDesk (https://github.com/rustdesk/rustdesk), '
        'logiciel libre publié sous licence GNU Affero General Public License v3.0 '
        '(AGPL-3.0) : https://www.gnu.org/licenses/agpl-3.0.html');
    yield const LicenseEntryWithLineBreaks([
      "Photo d'accueil"
    ], 'Photo : Vitaly Gariev (https://unsplash.com/@silverkblack), '
        'utilisée selon la licence Unsplash (https://unsplash.com/license).');
  });
}

// ---------------------------------------------------------------------------
// Icones (jeu au trait arrondi, type Lucide) et illustrations

String _lucide(String body, double stroke) =>
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" '
    'stroke="currentColor" stroke-width="$stroke" stroke-linecap="round" '
    'stroke-linejoin="round">$body</svg>';

class _I {
  static const arrowRight = '<path d="M5 12h14"/><path d="m13 6 6 6-6 6"/>';
  static const arrowLeft = '<path d="M19 12H5"/><path d="m11 6-6 6 6 6"/>';
  static const chevron = '<path d="m9 18 6-6-6-6"/>';
  static const check = '<path d="m5 12 5 5 9-10"/>';
  static const x = '<path d="M18 6 6 18"/><path d="m6 6 12 12"/>';
  static const square = '<rect x="5" y="5" width="14" height="14" rx="2"/>';
  static const info =
      '<circle cx="12" cy="12" r="10"/><path d="M12 16v-4"/><path d="M12 8h.01"/>';
  static const help =
      '<circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3"/><path d="M12 17h.01"/>';
  static const bell =
      '<path d="M6 8a6 6 0 0 1 12 0c0 7 3 9 3 9H3s3-2 3-9"/><path d="M10.3 21a1.94 1.94 0 0 0 3.4 0"/>';
  static const hand =
      '<path d="M18 11V6a2 2 0 0 0-4 0v5"/><path d="M14 10V4a2 2 0 0 0-4 0v6"/><path d="M10 10.5V6a2 2 0 0 0-4 0v8"/><path d="M18 8a2 2 0 1 1 4 0v6a8 8 0 0 1-8 8h-2c-2.8 0-4.5-.9-5.9-2.3l-3.6-3.6a2 2 0 0 1 2.8-2.8L7 15"/>';
  static const headset =
      '<path d="M3 14h3a2 2 0 0 1 2 2v3a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a9 9 0 0 1 18 0v7a2 2 0 0 1-2 2h-1a2 2 0 0 1-2-2v-3a2 2 0 0 1 2-2h3"/>';
  static const smartphone =
      '<rect x="5" y="2" width="14" height="20" rx="3"/><path d="M12 18h.01"/>';
  static const phone =
      '<path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.8 19.8 0 0 1-8.6-3.1 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.1 4.2 2 2 0 0 1 4.1 2h3a2 2 0 0 1 2 1.7c.1.9.4 1.8.7 2.7a2 2 0 0 1-.5 2.1L8 9.8a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.4c.9.3 1.8.6 2.7.7a2 2 0 0 1 1.7 2z"/>';
  static const shield =
      '<path d="M20 13c0 5-3.5 7.5-7.7 9a1 1 0 0 1-.7 0C7.5 20.5 4 18 4 13V6a1 1 0 0 1 1-1c2 0 4.5-1.2 6.2-2.7a1.2 1.2 0 0 1 1.6 0C14.5 3.8 17 5 19 5a1 1 0 0 1 1 1z"/>';
  static const shieldCheck = '$shield<path d="m9 12 2 2 4-4"/>';
  static const eye =
      '<path d="M2 12s3.6-7 10-7 10 7 10 7-3.6 7-10 7-10-7-10-7z"/><circle cx="12" cy="12" r="3"/>';
  static const lock =
      '<rect x="3" y="11" width="18" height="11" rx="2"/><path d="M7 11V7a5 5 0 0 1 10 0v4"/>';
  static const stopCircle =
      '<circle cx="12" cy="12" r="10"/><rect x="9" y="9" width="6" height="6" rx="1"/>';
  static const refresh =
      '<path d="M21 12a9 9 0 1 1-3-6.7L21 8"/><path d="M21 3v5h-5"/>';
  static const wifi =
      '<path d="M5 12.6a10 10 0 0 1 14 0"/><path d="M8.5 16.4a5 5 0 0 1 7 0"/><path d="M12 20h.01"/>';
  static const wifiOff =
      '<path d="M12 20h.01"/><path d="M8.5 16.4a5 5 0 0 1 7 0"/><path d="M5 12.9a10 10 0 0 1 5.2-2.7"/><path d="M19 12.9a10 10 0 0 0-2-1.5"/><path d="M2 8.8a15 15 0 0 1 4.2-2.6"/><path d="M22 8.8a15 15 0 0 0-11.3-3.8"/><path d="m2 2 20 20"/>';
  static const clock =
      '<circle cx="12" cy="12" r="10"/><path d="M12 6v6l4 2"/>';
  static const play =
      '<circle cx="12" cy="12" r="10"/><path d="m10 8 6 4-6 4z"/>';
  static const mail =
      '<rect x="2" y="4" width="20" height="16" rx="2"/><path d="m22 7-10 6L2 7"/>';
  static const file =
      '<path d="M15 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V7z"/><path d="M14 2v5h6"/><path d="M9 13h6M9 17h4"/>';
  static const extLink =
      '<path d="M15 3h6v6"/><path d="M10 14 21 3"/><path d="M18 13v6a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h6"/>';
  static const code = '<path d="m16 18 6-6-6-6"/><path d="m8 6-6 6 6 6"/>';
  static const userCheck =
      '<circle cx="9" cy="7" r="4"/><path d="M3 21v-2a4 4 0 0 1 4-4h4a4 4 0 0 1 4 4v2"/><path d="m16 11 2 2 4-4"/>';
}

class _Art {
  static const step1 =
      '<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="14" y="4" width="20" height="40" rx="5" stroke="#1E1EE2" stroke-width="2.5"/><rect x="18" y="26" width="12" height="8" rx="2" fill="#1E1EE2"/><path d="M20 13h8M20 18h5" stroke="#2799FF" stroke-width="2.5" stroke-linecap="round"/></svg>';
  static const step2 =
      '<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg"><path d="M14 8c-3 0-5 2-5 5 0 14 12 27 26 27 3 0 5-2 5-5v-4l-8-3-4 4c-5-2-9-6-11-11l4-4-3-8z" stroke="#1E1EE2" stroke-width="2.5" stroke-linejoin="round"/><path d="M30 8h10M30 14h6" stroke="#2799FF" stroke-width="2.5" stroke-linecap="round"/></svg>';
  static const step3 =
      '<svg viewBox="0 0 48 48" fill="none" xmlns="http://www.w3.org/2000/svg"><rect x="6" y="8" width="36" height="24" rx="4" stroke="#1E1EE2" stroke-width="2.5"/><path d="M18 40h12M24 32v8" stroke="#1E1EE2" stroke-width="2.5" stroke-linecap="round"/><circle cx="24" cy="20" r="5" stroke="#2799FF" stroke-width="2.5"/><path d="M13 20s4-7 11-7 11 7 11 7-4 7-11 7-11-7-11-7z" stroke="#2799FF" stroke-width="2" stroke-linejoin="round"/></svg>';
  static const shield =
      '<svg viewBox="0 0 210 200" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="105" cy="100" r="92" fill="#1E1EE2" fill-opacity="0.35"/><path d="M105 28l58 22v42c0 38-25 66-58 80-33-14-58-42-58-80V50l58-22z" fill="#1E1EE2" stroke="#2799FF" stroke-width="3" stroke-linejoin="round"/><rect x="82" y="88" width="46" height="38" rx="8" fill="#D7ECFF"/><path d="M91 88v-10a14 14 0 0 1 28 0v10" stroke="#D7ECFF" stroke-width="5" stroke-linecap="round"/><circle cx="105" cy="104" r="5" fill="#0C0C3D"/><path d="M105 108v8" stroke="#0C0C3D" stroke-width="4" stroke-linecap="round"/><circle cx="168" cy="44" r="16" fill="#21D859"/><path d="M161 44l5 5 9-10" stroke="#0C0C3D" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/><circle cx="36" cy="150" r="7" fill="#2799FF"/><circle cx="182" cy="150" r="5" fill="#A1D0FF"/></svg>';
  static const request =
      '<svg viewBox="0 0 200 180" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="100" cy="90" r="86" fill="#2799FF" fill-opacity="0.22"/><circle cx="100" cy="90" r="62" fill="#2799FF" fill-opacity="0.3"/><circle cx="100" cy="90" r="44" fill="#D7ECFF"/><circle cx="100" cy="80" r="14" stroke="#1E1EE2" stroke-width="4"/><path d="M76 116c4-12 13-18 24-18s20 6 24 18" stroke="#1E1EE2" stroke-width="4" stroke-linecap="round"/><path d="M80 80a20 20 0 0 1 40 0" stroke="#1E1EE2" stroke-width="4" stroke-linecap="round"/><rect x="76" y="76" width="7" height="13" rx="3.5" fill="#1E1EE2"/><rect x="117" y="76" width="7" height="13" rx="3.5" fill="#1E1EE2"/><circle cx="152" cy="44" r="18" fill="#21D859"/><path d="M144 44h16M152 36v16" stroke="#0C0C3D" stroke-width="3" stroke-linecap="round"/></svg>';
  static const session =
      '<svg viewBox="0 0 230 200" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="115" cy="100" r="96" fill="#1E1EE2" fill-opacity="0.35"/><rect x="20" y="40" width="96" height="68" rx="8" fill="#1E1EE2" stroke="#2799FF" stroke-width="3"/><path d="M56 124h24M68 108v16" stroke="#2799FF" stroke-width="3" stroke-linecap="round"/><rect x="30" y="50" width="76" height="48" rx="3" fill="#0C0C3D"/><rect x="54" y="58" width="28" height="34" rx="4" fill="#D7ECFF"/><rect x="146" y="30" width="64" height="124" rx="12" fill="#D7ECFF"/><rect x="153" y="42" width="50" height="94" rx="4" fill="#FFFFFF"/><rect x="160" y="52" width="36" height="7" rx="3.5" fill="#1E1EE2"/><rect x="160" y="66" width="26" height="5" rx="2.5" fill="#A1D0FF"/><rect x="160" y="80" width="36" height="22" rx="4" fill="#E8F5FF"/><circle cx="184" cy="118" r="10" stroke="#21D859" stroke-width="3"/><path d="M189 124l8 13-5 1 3 6-3 2-3-6-4 3z" fill="#FFFFFF" stroke="#0C0C3D" stroke-width="1.6" stroke-linejoin="round"/><circle cx="122" cy="74" r="2" fill="#21D859"/><circle cx="131" cy="74" r="4" fill="#21D859"/><circle cx="140" cy="74" r="2" fill="#21D859"/></svg>';
  static const done =
      '<svg viewBox="0 0 200 190" fill="none" xmlns="http://www.w3.org/2000/svg"><circle cx="100" cy="95" r="88" fill="#D9FFE7"/><circle cx="100" cy="95" r="56" fill="#21D859"/><path d="M76 96l16 16 32-34" stroke="#0C0C3D" stroke-width="9" stroke-linecap="round" stroke-linejoin="round"/><circle cx="30" cy="48" r="7" fill="#1E1EE2"/><circle cx="172" cy="62" r="5" fill="#2799FF"/><rect x="160" y="140" width="12" height="12" rx="2" fill="#1E1EE2" transform="rotate(20 166 146)"/><rect x="24" y="138" width="10" height="10" rx="2" fill="#A1D0FF" transform="rotate(-15 29 143)"/></svg>';
}

class _Icon extends StatelessWidget {
  final String body;
  final double size;
  final Color color;
  final double stroke;
  const _Icon(this.body,
      {this.size = 22, this.color = _navy, this.stroke = 2});

  @override
  Widget build(BuildContext context) => SvgPicture.string(
        _lucide(body, stroke),
        width: size,
        height: size,
        theme: SvgTheme(currentColor: color),
      );
}

class _ArtView extends StatelessWidget {
  final String svg;
  final double width;
  final double height;
  const _ArtView(this.svg, {required this.width, required this.height});

  @override
  Widget build(BuildContext context) => Center(
      child: SvgPicture.string(svg,
          width: width, height: height, excludeFromSemantics: true));
}

// ---------------------------------------------------------------------------
// Elements communs

/// Colonne qui remplit l'ecran (boutons en bas) et defile si besoin.
class _Fill extends StatelessWidget {
  final EdgeInsets padding;
  final List<Widget> children;
  const _Fill({required this.padding, required this.children});

  @override
  Widget build(BuildContext context) => CustomScrollView(slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: padding,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children),
          ),
        ),
      ]);
}

class _Btn extends StatelessWidget {
  final String label;
  final String? icon;
  final bool iconAfter;
  final VoidCallback? onTap;
  final Color bg;
  final Color fg;
  final Color? border;
  final double height;
  final double fontSize;
  final FontWeight weight;
  const _Btn(this.label,
      {this.icon,
      this.iconAfter = false,
      required this.onTap,
      this.bg = _sapphire,
      this.fg = Colors.white,
      this.border,
      this.height = 60,
      this.fontSize = 18,
      this.weight = FontWeight.w600});

  @override
  Widget build(BuildContext context) {
    final iconW = icon == null
        ? null
        : _Icon(icon!, size: fontSize + 4, color: fg, stroke: 2.2);
    return Material(
      color: bg,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: border == null
            ? BorderSide.none
            : BorderSide(color: border!, width: 2),
      ),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (iconW != null && !iconAfter) ...[
                  iconW,
                  const SizedBox(width: 10)
                ],
                Flexible(
                  child: Text(label,
                      textAlign: TextAlign.center,
                      style: _ts(fontSize,
                          weight: weight, color: fg, height: 1.25)),
                ),
                if (iconW != null && iconAfter) ...[
                  const SizedBox(width: 10),
                  iconW
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bouton rond 44 px (retour, informations, nouveau code).
class _Round extends StatelessWidget {
  final String icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;
  final String label;
  const _Round(this.icon,
      {required this.bg,
      required this.fg,
      required this.onTap,
      required this.label});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: label,
        child: Material(
          color: bg,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: _Icon(icon, color: fg, stroke: 2.2)),
            ),
          ),
        ),
      );
}

class _SkipButton extends StatelessWidget {
  final Color color;
  final VoidCallback onTap;
  const _SkipButton({required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(foregroundColor: color),
        child: Text('Passer le tutoriel',
            style: _ts(15, weight: FontWeight.w500, color: color)),
      );
}

class _Dots extends StatelessWidget {
  final int index;
  final Color active;
  final Color inactive;
  final MainAxisAlignment align;
  const _Dots(this.index,
      {this.active = _sapphire,
      this.inactive = _line,
      this.align = MainAxisAlignment.center});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: align,
        children: [
          for (var i = 0; i < 4; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              margin: EdgeInsets.only(right: i == 3 ? 0 : 8),
              width: i == index ? 28 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i == index ? active : inactive,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
        ],
      );
}

class _Eyebrow extends StatelessWidget {
  final String text;
  final Color color;
  final TextAlign align;
  const _Eyebrow(this.text,
      {this.color = _muted, this.align = TextAlign.start});

  @override
  Widget build(BuildContext context) => Text(text,
      textAlign: align,
      style: _ts(14,
          weight: FontWeight.w500,
          color: color,
          height: 1.4,
          spacing: 0.56,
          family: _tech));
}

/// Titre avec une expression mise en valeur (charte : une seule par titre).
class _Headline extends StatelessWidget {
  final String before;
  final String accent;
  final String after;
  final double size;
  final Color color;
  final Color accentColor;
  final TextAlign align;
  const _Headline(this.before, this.accent, this.after,
      {this.size = 30,
      this.color = _navy,
      this.accentColor = _sapphire,
      this.align = TextAlign.start});

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          TextSpan(text: before),
          TextSpan(text: accent, style: TextStyle(color: accentColor)),
          TextSpan(text: after),
        ]),
        textAlign: align,
        style: _ts(size,
            weight: FontWeight.w600, color: color, height: 1.2, spacing: -0.3),
      );
}

class _Seg {
  final String text;
  final VoidCallback? onTap;
  final bool bold;
  const _Seg(this.text, {this.onTap, this.bold = false});
}

/// Texte avec liens et passages en gras.
class _RichLine extends StatefulWidget {
  final List<_Seg> segs;
  final TextStyle style;
  final Color boldColor;
  final TextAlign align;
  const _RichLine(this.segs,
      {required this.style,
      this.boldColor = _navy,
      this.align = TextAlign.start});

  @override
  State<_RichLine> createState() => _RichLineState();
}

class _RichLineState extends State<_RichLine> {
  final List<TapGestureRecognizer?> _recognizers = [];

  void _build() {
    for (final r in _recognizers) {
      r?.dispose();
    }
    _recognizers
      ..clear()
      ..addAll(widget.segs.map((s) =>
          s.onTap == null ? null : (TapGestureRecognizer()..onTap = s.onTap)));
  }

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void didUpdateWidget(covariant _RichLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    _build();
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(children: [
          for (var i = 0; i < widget.segs.length; i++)
            TextSpan(
              text: widget.segs[i].text,
              recognizer: _recognizers[i],
              style: _recognizers[i] != null
                  ? TextStyle(
                      color: _sapphire, fontWeight: FontWeight.w500)
                  : widget.segs[i].bold
                      ? TextStyle(
                          color: widget.boldColor,
                          fontWeight: FontWeight.w600)
                      : null,
            ),
        ]),
        textAlign: widget.align,
        style: widget.style,
      );
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  final Color dot;
  const _Pill(this.text, {required this.bg, required this.fg, required this.dot});

  @override
  Widget build(BuildContext context) => Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
            color: bg, borderRadius: BorderRadius.circular(999)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
          const SizedBox(width: 8),
          Text(text, style: _ts(14, weight: FontWeight.w600, color: fg, height: 1.2)),
        ]),
      );
}

class _IconTile extends StatelessWidget {
  final String icon;
  final double size;
  final double iconSize;
  final double radius;
  const _IconTile(this.icon,
      {this.size = 56, this.iconSize = 30, this.radius = 16});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
            color: _ice, borderRadius: BorderRadius.circular(radius)),
        alignment: Alignment.center,
        child: _Icon(icon, size: iconSize, color: _sapphire),
      );
}

// ---------------------------------------------------------------------------
// Accueil de l'app

class SfaitSimpleHome extends StatefulWidget {
  const SfaitSimpleHome({Key? key}) : super(key: key);

  @override
  State<SfaitSimpleHome> createState() => _SfaitSimpleHomeState();
}

class _SfaitSimpleHomeState extends State<SfaitSimpleHome> {
  late bool _onboarded =
      bind.mainGetLocalOption(key: _kOnboardingDone) == 'Y';

  @override
  void initState() {
    super.initState();
    _registerLicenses();
    _applySfaitDefaults();
  }

  /// Reglages imposes : code a usage unique en chiffres (facile a dicter),
  /// acceptation par code OU par bouton, pas de bulle flottante.
  Future<void> _applySfaitDefaults() async {
    final approve = await bind.mainGetOption(key: kOptionApproveMode);
    if (approve == 'password' || approve == 'click') {
      await gFFI.serverModel.setApproveMode(defaultOptionApproveMode);
    }
    final method = await bind.mainGetOption(key: kOptionVerificationMethod);
    if (method == kUsePermanentPassword) {
      await bind.mainSetOption(
          key: kOptionVerificationMethod, value: kUseBothPasswords);
    }
    if (!await mainGetBoolOption(kOptionAllowNumericOneTimePassword)) {
      await mainSetBoolOption(kOptionAllowNumericOneTimePassword, true);
      await bind.mainUpdateTemporaryPassword();
    }
    await bind.mainSetLocalOption(
        key: kOptionDisableFloatingWindow, value: 'Y');
    gFFI.serverModel.updatePasswordModel();
  }

  @override
  Widget build(BuildContext context) {
    return _styled(_onboarded
        ? const _MainScreen()
        : _Onboarding(onDone: () async {
            await bind.mainSetLocalOption(key: _kOnboardingDone, value: 'Y');
            if (mounted) setState(() => _onboarded = true);
          }));
  }
}

// ---------------------------------------------------------------------------
// Parcours de prise en main (4 pages)

class _Onboarding extends StatefulWidget {
  final VoidCallback onDone;
  const _Onboarding({required this.onDone});

  @override
  State<_Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<_Onboarding> {
  final _controller = PageController();
  int _page = 0;

  void _go(int page) => _controller.animateToPage(page,
      duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _page > 0) _go(_page - 1);
      },
      child: Scaffold(
        backgroundColor: _surface,
        body: PageView(
          controller: _controller,
          onPageChanged: (p) => setState(() => _page = p),
          children: [
            _WelcomePage(onNext: () => _go(1), onSkip: widget.onDone),
            _HowPage(
                onBack: () => _go(0), onNext: () => _go(2), onSkip: widget.onDone),
            _SafetyPage(
                onBack: () => _go(1), onNext: () => _go(3), onSkip: widget.onDone),
            _PermsPage(onBack: () => _go(2), onDone: widget.onDone),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  final VoidCallback onNext;
  final VoidCallback onSkip;
  const _WelcomePage({required this.onNext, required this.onSkip});

  @override
  Widget build(BuildContext context) {
    final panel =
        (MediaQuery.of(context).size.height * 0.46).clamp(260.0, 440.0);
    return _sysUi(
      statusLight: true,
      nav: _surface,
      navLight: false,
      child: Column(children: [
        SizedBox(
          height: panel,
          child: ClipRRect(
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(24)),
            child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: _sapphire),
              Image.asset('$_assets/welcome_photo.jpg',
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.2, -0.6),
                  excludeFromSemantics: true),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xEB1E1EE2),
                      Color(0x8C1E1EE2),
                      Color(0x001E1EE2),
                      Color(0x001E1EE2),
                      Color(0x591E1EE2),
                    ],
                    stops: [0, 0.18, 0.4, 0.78, 1],
                  ),
                ),
              ),
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 12, 0),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Row(children: [
                      Image.asset('$_assets/logo_sky.png',
                          height: 26, semanticLabel: 'SFAIT'),
                      const Spacer(),
                      _SkipButton(color: _sky, onTap: onSkip),
                    ]),
                  ),
                ),
              ),
            ]),
          ),
        ),
        Expanded(
          child: SafeArea(
            top: false,
            child: _Fill(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
              children: [
                const _Dots(0, align: MainAxisAlignment.start),
                const SizedBox(height: 16),
                const _Eyebrow('SFAIT REMOTE ASSISTANT'),
                const SizedBox(height: 12),
                const _Headline('Votre technicien, ', 'à vos côtés',
                    ' en un instant'),
                const SizedBox(height: 12),
                Text(
                    'Un souci sur votre téléphone ? Votre technicien SFAIT regarde votre écran avec vous et vous guide pas à pas.',
                    style: _ts(17, color: _muted, height: 1.55)),
                const Spacer(),
                const SizedBox(height: 20),
                _Btn('Découvrir',
                    icon: _I.arrowRight, iconAfter: true, onTap: onNext),
              ],
            ),
          ),
        ),
      ]),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String number;
  final String art;
  final String title;
  final String text;
  const _StepCard(this.number, this.art, this.title, this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
                color: _ice, borderRadius: BorderRadius.circular(18)),
            alignment: Alignment.center,
            child: SvgPicture.string(art,
                width: 44, height: 44, excludeFromSemantics: true),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(number,
                      style: _ts(15,
                          weight: FontWeight.w600,
                          color: _sapphire,
                          height: 1.3,
                          family: _tech)),
                  const SizedBox(height: 2),
                  Text(title,
                      style: _ts(18, weight: FontWeight.w600, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(text, style: _ts(15, color: _muted, height: 1.45)),
                ]),
          ),
        ]),
      );
}

class _HowPage extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  const _HowPage(
      {required this.onBack, required this.onNext, required this.onSkip});

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: SafeArea(
          child: _Fill(
            padding: const EdgeInsets.all(24),
            children: [
              Row(children: [
                _Round(_I.arrowLeft,
                    bg: Colors.white, fg: _navy, onTap: onBack, label: 'Retour'),
                const Spacer(),
                _SkipButton(color: _muted, onTap: onSkip),
              ]),
              const SizedBox(height: 20),
              const _Eyebrow('COMMENT ÇA MARCHE'),
              const SizedBox(height: 8),
              const _Headline('Trois étapes, ', "c'est tout", ''),
              const SizedBox(height: 24),
              const _StepCard('1', _Art.step1,
                  "Touchez « Démarrer l'assistance »",
                  'Quand votre technicien vous le demande.'),
              const SizedBox(height: 14),
              const _StepCard('2', _Art.step2, 'Dictez le numéro et le code',
                  "Ils s'affichent en grand à l'écran."),
              const SizedBox(height: 14),
              const _StepCard('3', _Art.step3, 'Votre technicien vous guide',
                  'Il voit votre écran et vous montre où toucher.'),
              const Spacer(),
              const SizedBox(height: 24),
              const _Dots(1),
              const SizedBox(height: 20),
              _Btn('Continuer',
                  icon: _I.arrowRight, iconAfter: true, onTap: onNext),
            ],
          ),
        ),
      );
}

class _SafetyPage extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onNext;
  final VoidCallback onSkip;
  const _SafetyPage(
      {required this.onBack, required this.onNext, required this.onSkip});

  Widget _bullet(List<_Seg> segs) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration:
                const BoxDecoration(color: _green, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const _Icon(_I.check, size: 18, color: _navy, stroke: 3),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: _RichLine(segs,
                style: _ts(17, color: _ice, height: 1.5),
                boldColor: Colors.white),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: true,
        nav: _navy,
        navLight: true,
        child: ColoredBox(
          color: _navy,
          child: SafeArea(
            child: _Fill(
              padding: const EdgeInsets.all(24),
              children: [
                Row(children: [
                  _Round(_I.arrowLeft,
                      bg: _sapphire,
                      fg: Colors.white,
                      onTap: onBack,
                      label: 'Retour'),
                  const Spacer(),
                  _SkipButton(color: _cloud, onTap: onSkip),
                ]),
                const SizedBox(height: 12),
                const _ArtView(_Art.shield, width: 210, height: 200),
                const SizedBox(height: 16),
                const _Eyebrow('VOTRE SÉCURITÉ', color: _cloud),
                const SizedBox(height: 8),
                const _Headline('Vous gardez ', 'le contrôle', '',
                    color: Colors.white, accentColor: _cloud),
                const SizedBox(height: 22),
                _bullet(const [
                  _Seg("Rien n'est partagé "),
                  _Seg('sans votre accord', bold: true),
                  _Seg(', à chaque fois.'),
                ]),
                const SizedBox(height: 16),
                _bullet(const [
                  _Seg('Votre technicien '),
                  _Seg('voit votre écran', bold: true),
                  _Seg(', mais ne peut pas toucher à votre téléphone.'),
                ]),
                const SizedBox(height: 16),
                _bullet(const [
                  _Seg('Vous '),
                  _Seg('arrêtez quand vous voulez', bold: true),
                  _Seg(", d'un seul bouton."),
                ]),
                const SizedBox(height: 16),
                _bullet(const [
                  _Seg('Connexion '),
                  _Seg('chiffrée', bold: true),
                  _Seg(", rien n'est enregistré."),
                ]),
                const Spacer(),
                const SizedBox(height: 24),
                const _Dots(2, active: _circuit, inactive: _violet),
                const SizedBox(height: 20),
                _Btn('Continuer',
                    icon: _I.arrowRight, iconAfter: true, onTap: onNext),
              ],
            ),
          ),
        ),
      );
}

class _PermsPage extends StatelessWidget {
  final VoidCallback onBack;
  final VoidCallback onDone;
  const _PermsPage({required this.onBack, required this.onDone});

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: SafeArea(
          child: _Fill(
            padding: const EdgeInsets.all(24),
            children: [
              Row(children: [
                _Round(_I.arrowLeft,
                    bg: Colors.white, fg: _navy, onTap: onBack, label: 'Retour'),
              ]),
              const SizedBox(height: 20),
              const _Eyebrow('DERNIÈRE ÉTAPE'),
              const SizedBox(height: 8),
              const _Headline('Deux petites ', 'autorisations', ''),
              const SizedBox(height: 10),
              Text(
                  "Elles rendent l'assistance plus simple. Vous pouvez les changer plus tard.",
                  style: _ts(16, color: _muted)),
              const SizedBox(height: 22),
              const _PermissionCards(showLater: true),
              const Spacer(),
              const SizedBox(height: 24),
              const _Dots(3),
              const SizedBox(height: 16),
              _Btn("C'est parti",
                  icon: _I.arrowRight, iconAfter: true, onTap: onDone),
              const SizedBox(height: 14),
              _RichLine([
                const _Seg('En continuant, vous acceptez les '),
                const _Seg("conditions d'utilisation",
                    onTap: _openTerms),
                const _Seg(' et la '),
                _Seg('politique de confidentialité',
                    onTap: () => _push(context, const _LegalScreen())),
                const _Seg('.'),
              ],
                  style: _ts(13, color: _muted),
                  align: TextAlign.center),
            ],
          ),
        ),
      );
}

void _openTerms() => _openUrl(_termsUrl);

/// Cartes d'autorisations (parcours + ecran Informations).
class _PermissionCards extends StatefulWidget {
  final bool showLater;
  const _PermissionCards({this.showLater = false});

  @override
  State<_PermissionCards> createState() => _PermissionCardsState();
}

class _PermissionCardsState extends State<_PermissionCards>
    with WidgetsBindingObserver {
  bool? _notif;
  bool? _pointer;
  bool _later = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    final notif = androidVersion < 33
        ? true
        : await AndroidPermissionManager.check(kAndroid13Notification);
    final pointer = androidVersion < 23
        ? true
        : await AndroidPermissionManager.check(kSystemAlertWindow);
    if (mounted) {
      setState(() {
        _notif = notif;
        _pointer = pointer;
      });
    }
  }

  Future<void> _askNotif() async {
    await gFFI.serverModel.checkRequestNotificationPermission();
    await _refresh();
  }

  Future<void> _askPointer() async {
    await gFFI.serverModel.checkFloatingWindowPermission();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final allow =
        _Btn('Autoriser', onTap: _askPointer, height: 48, fontSize: 16);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PermCard(
          icon: _I.bell,
          title: 'Notifications',
          text: "Pour vous prévenir quand l'assistance est terminée.",
          granted: _notif,
          actions: _Btn('Autoriser',
              onTap: _askNotif, height: 48, fontSize: 16),
        ),
        const SizedBox(height: 14),
        _PermCard(
          icon: _I.hand,
          title: 'Main de guidage',
          text:
              "Une main s'affiche pour vous montrer où toucher. Elle ne touche rien à votre place.",
          granted: _pointer,
          actions: widget.showLater && !_later
              ? Row(children: [
                  Expanded(child: allow),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _Btn('Plus tard',
                        onTap: () => setState(() => _later = true),
                        bg: Colors.transparent,
                        fg: _sapphire,
                        border: _sapphire,
                        height: 48,
                        fontSize: 16),
                  ),
                ])
              : allow,
          hint: _later
              ? "Vous pourrez l'activer plus tard depuis l'écran Informations."
              : "Android va ouvrir un réglage : activez l'interrupteur, puis revenez avec la flèche retour.",
        ),
      ],
    );
  }
}

class _PermCard extends StatelessWidget {
  final String icon;
  final String title;
  final String text;
  final bool? granted;
  final Widget actions;
  final String? hint;
  const _PermCard(
      {required this.icon,
      required this.title,
      required this.text,
      required this.granted,
      required this.actions,
      this.hint});

  @override
  Widget build(BuildContext context) {
    Widget bottom;
    if (granted == true) {
      bottom = Container(
        height: 48,
        decoration: BoxDecoration(
            color: _green, borderRadius: BorderRadius.circular(6)),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const _Icon(_I.check, size: 20, color: _navy, stroke: 2.6),
          const SizedBox(width: 8),
          Text('Autorisé',
              style: _ts(16, weight: FontWeight.w600, height: 1.2)),
        ]),
      );
    } else if (granted == null) {
      bottom = const SizedBox(height: 48);
    } else {
      bottom = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          actions,
          if (hint != null) ...[
            const SizedBox(height: 10),
            Text(hint!, style: _ts(13, color: _muted, height: 1.45)),
          ],
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            _IconTile(icon),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: _ts(18, weight: FontWeight.w600, height: 1.3)),
                  const SizedBox(height: 2),
                  Text(text, style: _ts(15, color: _muted, height: 1.45)),
                ],
              ),
            ),
          ]),
          const SizedBox(height: 14),
          bottom,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Ecran principal : un ecran par etape de l'assistance

class _MainScreen extends StatefulWidget {
  const _MainScreen();

  @override
  State<_MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<_MainScreen> with WidgetsBindingObserver {
  Timer? _timer;
  // Arret automatique quand le technicien ferme sa session.
  bool _hadSession = false;
  bool _ended = false;
  Timer? _endTimer;
  DateTime? _sessionStart;
  DateTime? _dropAt;
  Duration? _lastDuration;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    gFFI.serverModel.checkAndroidPermission();
    gFFI.serverModel.addListener(_onModelChanged);
    _timer = periodic_immediate(const Duration(seconds: 3), () async {
      await gFFI.serverModel.fetchID();
      gFFI.invokeMethod("check_service");
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      gFFI.invokeMethod("check_service");
      gFFI.serverModel.updateClientState();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _endTimer?.cancel();
    gFFI.serverModel.removeListener(_onModelChanged);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  static bool _inSession(ServerModel m) =>
      m.clients.any((c) => !c.disconnected && c.authorized);

  Duration? _durationUntil(DateTime? end) {
    final start = _sessionStart;
    if (start == null) return null;
    return (end ?? DateTime.now()).difference(start);
  }

  void _onModelChanged() {
    final m = gFFI.serverModel;
    if (!m.isStart) {
      _hadSession = false;
      _sessionStart = null;
      _endTimer?.cancel();
      _endTimer = null;
      return;
    }
    if (_inSession(m)) {
      _hadSession = true;
      _sessionStart ??= DateTime.now();
      _endTimer?.cancel();
      _endTimer = null;
    } else if (_hadSession && _endTimer == null) {
      _dropAt = DateTime.now();
      // Quelques secondes de marge si le technicien se reconnecte (coupure reseau).
      _endTimer = Timer(const Duration(seconds: 8), () async {
        _endTimer = null;
        final m = gFFI.serverModel;
        if (!m.isStart || _inSession(m)) return;
        _lastDuration = _durationUntil(_dropAt);
        _ended = true;
        await m.stopService();
        gFFI.invokeMethod("sfait_session_ended", true);
        if (mounted) setState(() {});
      });
    }
  }

  void _clearEnded() {
    gFFI.invokeMethod("sfait_session_ended", false);
    setState(() => _ended = false);
  }

  Future<void> _start() async {
    _clearEnded();
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      barrierColor: const Color(0x990C0C3D),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _styled(const _ShareSheet()),
    );
    if (ok != true) return;
    await gFFI.serverModel.checkRequestNotificationPermission();
    // Main de guidage : la souris du technicien n'est transmise que si
    // l'autorisation "saisie" est active. Sans service d'accessibilite,
    // le telephone ne fait que l'afficher (aucun controle possible).
    final pointerOk = await AndroidPermissionManager.check(kSystemAlertWindow);
    await bind.mainSetOption(
        key: kOptionEnableKeyboard, value: pointerOk ? 'Y' : 'N');
    // Un nouveau code a chaque assistance.
    await bind.mainUpdateTemporaryPassword();
    gFFI.serverModel.updatePasswordModel();
    await gFFI.serverModel.startService();
  }

  Future<void> _stop() async {
    await gFFI.serverModel.stopService();
  }

  /// Arret par la personne pendant la session : on affiche le bilan.
  Future<void> _stopSession() async {
    _endTimer?.cancel();
    _endTimer = null;
    _lastDuration = _durationUntil(null);
    _ended = true;
    await gFFI.serverModel.stopService();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Consumer<ServerModel>(builder: (context, m, _) {
        final active = m.clients.where((c) => !c.disconnected).toList();
        final pending = active.where((c) => !c.authorized).toList();
        late final String key;
        late final Widget body;
        if (_ended && !m.isStart) {
          key = 'ended';
          body = _EndedView(duration: _lastDuration, onHome: _clearEnded);
        } else if (!m.isStart) {
          key = 'home';
          body = _HomeView(onStart: _start);
        } else if (!m.mediaOk) {
          key = 'consent';
          body = _ConsentView(onCancel: _stop);
        } else if (pending.isNotEmpty) {
          final c = pending.first;
          key = 'request';
          body = _RequestView(
            name: c.name,
            onAllow: () => m.sendLoginResponse(c, true),
            onDeny: () => m.sendLoginResponse(c, false),
          );
        } else if (active.isNotEmpty) {
          key = 'session';
          body = _SessionView(
              start: _sessionStart ?? DateTime.now(), onStop: _stopSession);
        } else {
          key = 'code';
          body = _CodeView(m: m, onCancel: _stop);
        }
        return Scaffold(
          backgroundColor: _surface,
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            child: KeyedSubtree(key: ValueKey(key), child: body),
          ),
        );
      }),
    );
  }
}

class _NavCard extends StatelessWidget {
  final String icon;
  final String title;
  final String subtitle;
  final bool techSubtitle;
  final VoidCallback onTap;
  const _NavCard(
      {required this.icon,
      required this.title,
      required this.subtitle,
      this.techSubtitle = false,
      required this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration:
                    const BoxDecoration(color: _ice, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: _Icon(icon, size: 26, color: _sapphire),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _ts(17, weight: FontWeight.w600, height: 1.35)),
                    Text(
                      subtitle,
                      style: techSubtitle
                          ? _ts(17,
                              weight: FontWeight.w500,
                              color: _sapphire,
                              height: 1.35,
                              spacing: 0.34,
                              family: _tech)
                          : _ts(15, color: _muted, height: 1.35),
                    ),
                  ],
                ),
              ),
              const _Icon(_I.chevron, size: 22, color: _muted),
            ]),
          ),
        ),
      );
}

class _HomeView extends StatelessWidget {
  final VoidCallback onStart;
  const _HomeView({required this.onStart});

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: SafeArea(
          child: _Fill(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(children: [
                  Image.asset('$_assets/logo_sapphire.png',
                      height: 26, semanticLabel: 'SFAIT'),
                  const Spacer(),
                  _Round(_I.info,
                      bg: Colors.white,
                      fg: _navy,
                      label: 'Informations',
                      onTap: () => _push(context, const _InfoScreen())),
                ]),
              ),
              const SizedBox(height: 14),
              _HeroCard(onStart: onStart),
              const SizedBox(height: 14),
              const _NavCard(
                  icon: _I.phone,
                  title: 'Appeler SFAIT',
                  subtitle: _supportPhoneDisplay,
                  techSubtitle: true,
                  onTap: _callSupport),
              const SizedBox(height: 14),
              _NavCard(
                  icon: _I.help,
                  title: 'Comment ça marche ?',
                  subtitle: 'Revoir la présentation',
                  onTap: () => _replayTutorial(context)),
              const Spacer(),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                    color: _ice, borderRadius: BorderRadius.circular(24)),
                child: Row(children: [
                  const _Icon(_I.shieldCheck, size: 24, color: _sapphire),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _RichLine([
                      const _Seg("Rien n'est partagé sans votre accord. "),
                      _Seg('Voir la politique de confidentialité',
                          onTap: () => _push(context, const _LegalScreen())),
                    ], style: _ts(14, height: 1.45)),
                  ),
                ]),
              ),
            ],
          ),
        ),
      );
}

class _HeroCard extends StatelessWidget {
  final VoidCallback onStart;
  const _HeroCard({required this.onStart});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: ColoredBox(
          color: _sapphire,
          child: Stack(children: [
            Positioned(
              right: -24,
              top: -20,
              child: Container(
                width: 150,
                height: 150,
                decoration: const BoxDecoration(
                    color: Color(0x402799FF), shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: const BoxDecoration(
                      color: Color(0x402799FF), shape: BoxShape.circle),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: const BoxDecoration(
                          color: _green, shape: BoxShape.circle),
                      alignment: Alignment.center,
                      child:
                          const _Icon(_I.headset, size: 34, color: _navy),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text("Besoin d'aide ?",
                      style: _ts(30,
                          weight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.2)),
                  const SizedBox(height: 14),
                  Text(
                      'Touchez le bouton quand votre technicien SFAIT vous le demande.',
                      style: _ts(17, color: _sky)),
                  const SizedBox(height: 20),
                  _Btn("Démarrer l'assistance",
                      icon: _I.smartphone,
                      bg: _green,
                      fg: _navy,
                      height: 64,
                      fontSize: 19,
                      onTap: onStart),
                ],
              ),
            ),
          ]),
        ),
      );
}

/// Explication affichee avant la capture d'ecran (exigee par Google Play).
class _ShareSheet extends StatelessWidget {
  const _ShareSheet();

  Widget _row(String icon, String text) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: _Icon(icon, size: 22, color: _sapphire, stroke: 2.2),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: _ts(15, height: 1.45))),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final note = androidVersion >= 34
        ? "En cliquant sur Continuer, votre téléphone va vous demander de confirmer le partage : choisissez « Tout l'écran »."
        : 'En cliquant sur Continuer, votre téléphone va vous demander de confirmer le partage.';
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                    color: _line, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 20),
            const Align(
                alignment: Alignment.centerLeft,
                child: _IconTile(_I.eye, size: 64, iconSize: 34, radius: 18)),
            const SizedBox(height: 14),
            Text('Partager votre écran',
                style: _ts(26, weight: FontWeight.w600, height: 1.25)),
            const SizedBox(height: 14),
            _RichLine(const [
              _Seg("Pendant l'assistance, votre technicien SFAIT verra "),
              _Seg("tout ce qui s'affiche sur votre écran", bold: true),
              _Seg(', y compris vos notifications et messages.'),
            ], style: _ts(16, color: _muted, height: 1.55)),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                  color: _surface, borderRadius: BorderRadius.circular(16)),
              child: Column(children: [
                _row(_I.hand,
                    'Il ne peut pas toucher votre téléphone, seulement vous montrer où toucher.'),
                const SizedBox(height: 10),
                _row(_I.lock,
                    "La connexion est chiffrée et rien n'est enregistré."),
                const SizedBox(height: 10),
                _row(_I.stopCircle, 'Vous pouvez arrêter à tout moment.'),
              ]),
            ),
            const SizedBox(height: 14),
            Text(note, style: _ts(14, color: _muted)),
            const SizedBox(height: 18),
            _Btn('Continuer', onTap: () => Navigator.of(context).pop(true)),
            const SizedBox(height: 4),
            _Btn('Annuler',
                onTap: () => Navigator.of(context).pop(false),
                bg: Colors.transparent,
                fg: _sapphire,
                height: 52,
                fontSize: 17),
          ],
        ),
      ),
    );
  }
}

/// En attente de la confirmation Android (fenetre systeme de capture).
class _ConsentView extends StatelessWidget {
  final VoidCallback onCancel;
  const _ConsentView({required this.onCancel});

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: SafeArea(
          child: _Fill(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(children: [
                  Image.asset('$_assets/logo_sapphire.png',
                      height: 26, semanticLabel: 'SFAIT'),
                  const Spacer(),
                  const _Pill('Confirmation',
                      bg: _ice, fg: _sapphire, dot: _circuit),
                ]),
              ),
              const Spacer(),
              const SizedBox(height: 24),
              Center(
                child: SizedBox(
                  width: 120,
                  height: 120,
                  child: Stack(alignment: Alignment.center, children: [
                    Container(
                        decoration: const BoxDecoration(
                            color: _ice, shape: BoxShape.circle)),
                    const SizedBox(
                      width: 120,
                      height: 120,
                      child: CircularProgressIndicator(
                          strokeWidth: 3, color: _sapphire),
                    ),
                    const _Icon(_I.smartphone, size: 48, color: _sapphire),
                  ]),
                ),
              ),
              const SizedBox(height: 24),
              Text('Confirmez le partage',
                  textAlign: TextAlign.center,
                  style: _ts(28, weight: FontWeight.w600, height: 1.2)),
              const SizedBox(height: 12),
              Text(
                  androidVersion >= 34
                      ? "Votre téléphone vous pose une question : choisissez « Tout l'écran », puis touchez « Partager l'écran »."
                      : 'Votre téléphone vous pose une question : touchez « Commencer maintenant ».',
                  textAlign: TextAlign.center,
                  style: _ts(17, color: _muted, height: 1.55)),
              const Spacer(),
              const SizedBox(height: 24),
              _Btn('Annuler',
                  onTap: onCancel,
                  bg: Colors.transparent,
                  fg: _sapphire,
                  border: _sapphire,
                  fontSize: 17),
            ],
          ),
        ),
      );
}

class _CodeView extends StatelessWidget {
  final ServerModel m;
  final VoidCallback onCancel;
  const _CodeView({required this.m, required this.onCancel});

  static String _formatCode(String code) => code.length == 6
      ? '${code.substring(0, 3)} ${code.substring(3)}'
      : code;

  @override
  Widget build(BuildContext context) {
    final id = m.serverId.text;
    final code = m.serverPasswd.text;
    final hasCode = code.isNotEmpty && code != '-';
    late final Widget pill;
    late final String statusIcon;
    late final Color statusColor;
    late final String statusText;
    if (m.connectStatus == -1) {
      pill = const _Pill('Hors ligne', bg: _rubyTint, fg: _rubyText, dot: _ruby);
      statusIcon = _I.wifiOff;
      statusColor = _ruby;
      statusText =
          'Pas de connexion Internet. Vérifiez le Wi-Fi ou les données mobiles.';
    } else if (m.connectStatus == 0) {
      pill = const _Pill('Connexion…', bg: _ice, fg: _sapphire, dot: _cloud);
      statusIcon = _I.refresh;
      statusColor = _muted;
      statusText = 'Connexion en cours…';
    } else {
      pill = const _Pill('En attente', bg: _ice, fg: _sapphire, dot: _circuit);
      statusIcon = _I.wifi;
      statusColor = _green;
      statusText = 'Prêt. En attente de votre technicien.';
    }
    return _sysUi(
      statusLight: false,
      nav: _surface,
      navLight: false,
      child: SafeArea(
        child: _Fill(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(children: [
                Image.asset('$_assets/logo_sapphire.png',
                    height: 26, semanticLabel: 'SFAIT'),
                const Spacer(),
                pill,
              ]),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Headline(
                      'Donnez ces informations ', 'à votre technicien', '',
                      size: 28),
                  const SizedBox(height: 10),
                  Text('Lisez-les-lui au téléphone, chiffre par chiffre.',
                      style: _ts(16, color: _muted)),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
              decoration: BoxDecoration(
                  color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const _Eyebrow('NUMÉRO'),
                  const SizedBox(height: 6),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(id.isEmpty ? '…' : id,
                        style: _ts(40,
                            weight: FontWeight.w600,
                            height: 1.1,
                            spacing: 1.6,
                            family: _tech)),
                  ),
                ],
              ),
            ),
            if (hasCode) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 20),
                decoration: BoxDecoration(
                    color: _sapphire, borderRadius: BorderRadius.circular(24)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const _Eyebrow('CODE', color: _cloud),
                    const SizedBox(height: 6),
                    Row(children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(_formatCode(code),
                              style: _ts(40,
                                  weight: FontWeight.w600,
                                  color: Colors.white,
                                  height: 1.1,
                                  spacing: 3.2,
                                  family: _tech)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const _Round(_I.refresh,
                          bg: _circuit,
                          fg: Colors.white,
                          label: 'Nouveau code',
                          onTap: _newCode),
                    ]),
                    const SizedBox(height: 6),
                    Text('Le code change à chaque assistance.',
                        style: _ts(14, color: _sky)),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(children: [
                _Icon(statusIcon, size: 22, color: statusColor, stroke: 2.4),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(statusText,
                        style: _ts(15, color: _muted, height: 1.45))),
              ]),
            ),
            const Spacer(),
            const SizedBox(height: 20),
            const _Btn('Appeler SFAIT',
                icon: _I.phone,
                onTap: _callSupport,
                bg: Colors.transparent,
                fg: _sapphire,
                border: _sapphire,
                fontSize: 17),
            const SizedBox(height: 4),
            _Btn("Annuler l'assistance",
                onTap: onCancel,
                bg: Colors.transparent,
                fg: _muted,
                height: 48,
                fontSize: 16,
                weight: FontWeight.w500),
          ],
        ),
      ),
    );
  }
}

class _RequestView extends StatelessWidget {
  final String name;
  final VoidCallback onAllow;
  final VoidCallback onDeny;
  const _RequestView(
      {required this.name, required this.onAllow, required this.onDeny});

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: true,
        nav: _sapphire,
        navLight: true,
        child: ColoredBox(
          color: _sapphire,
          child: SafeArea(
            child: _Fill(
              padding: const EdgeInsets.all(24),
              children: [
                const SizedBox(height: 8),
                Center(
                    child: Image.asset('$_assets/logo_sky.png',
                        height: 26, semanticLabel: 'SFAIT')),
                const Spacer(),
                const SizedBox(height: 16),
                const _ArtView(_Art.request, width: 200, height: 180),
                const SizedBox(height: 16),
                const _Eyebrow('DEMANDE DE CONNEXION',
                    color: _cloud, align: TextAlign.center),
                const SizedBox(height: 16),
                Text('Votre technicien SFAIT souhaite voir votre écran',
                    textAlign: TextAlign.center,
                    style: _ts(28,
                        weight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.25)),
                const SizedBox(height: 16),
                Center(
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                        color: _navy, borderRadius: BorderRadius.circular(999)),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      const _Icon(_I.shieldCheck,
                          size: 20, color: _green, stroke: 2.2),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                            name.isNotEmpty ? name : 'Technicien SFAIT',
                            overflow: TextOverflow.ellipsis,
                            style: _ts(15,
                                weight: FontWeight.w500,
                                color: _sky,
                                height: 1.3)),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                    "N'acceptez que si vous êtes en contact avec SFAIT en ce moment.",
                    textAlign: TextAlign.center,
                    style: _ts(16, color: _sky)),
                const Spacer(),
                const SizedBox(height: 24),
                _Btn('Autoriser',
                    icon: _I.check,
                    onTap: onAllow,
                    bg: _green,
                    fg: _navy,
                    height: 64,
                    fontSize: 19),
                const SizedBox(height: 12),
                _Btn('Refuser',
                    icon: _I.x,
                    onTap: onDeny,
                    bg: Colors.transparent,
                    fg: Colors.white,
                    border: _sky),
              ],
            ),
          ),
        ),
      );
}

class _SessionView extends StatefulWidget {
  final DateTime start;
  final VoidCallback onStop;
  const _SessionView({required this.start, required this.onStop});

  @override
  State<_SessionView> createState() => _SessionViewState();
}

class _SessionViewState extends State<_SessionView> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _elapsed() {
    final d = DateTime.now().difference(widget.start);
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    final m = two(d.inMinutes.remainder(60));
    final s = two(d.inSeconds.remainder(60));
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: true,
        nav: _navy,
        navLight: true,
        child: ColoredBox(
          color: _navy,
          child: SafeArea(
            child: _Fill(
              padding: const EdgeInsets.all(24),
              children: [
                Row(children: [
                  Image.asset('$_assets/logo_sky.png',
                      height: 26, semanticLabel: 'SFAIT'),
                  const Spacer(),
                  const _Pill('En cours', bg: _green, fg: _navy, dot: _navy),
                ]),
                const Spacer(),
                const SizedBox(height: 16),
                const _ArtView(_Art.session, width: 230, height: 200),
                const SizedBox(height: 14),
                const _Headline('Votre technicien ', 'voit votre écran', '',
                    size: 28,
                    color: Colors.white,
                    accentColor: _cloud,
                    align: TextAlign.center),
                const SizedBox(height: 14),
                Text(
                    'Utilisez votre téléphone normalement. Sa main vous montre où toucher.',
                    textAlign: TextAlign.center,
                    style: _ts(17, color: _cloud, height: 1.55)),
                const SizedBox(height: 20),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const _Icon(_I.clock, size: 20, color: _cloud),
                  const SizedBox(width: 10),
                  Text(_elapsed(),
                      style: _ts(22,
                          weight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.2,
                          spacing: 1.3,
                          family: _tech)),
                ]),
                const Spacer(),
                const SizedBox(height: 24),
                _Btn('Arrêter le partage',
                    icon: _I.square,
                    onTap: widget.onStop,
                    bg: _ruby,
                    height: 64,
                    fontSize: 19),
                const SizedBox(height: 12),
                const _Btn('Appeler SFAIT',
                    icon: _I.phone,
                    onTap: _callSupport,
                    bg: Colors.transparent,
                    fg: _sky,
                    border: _circuit,
                    height: 56,
                    fontSize: 17),
              ],
            ),
          ),
        ),
      );
}

class _EndedView extends StatelessWidget {
  final Duration? duration;
  final VoidCallback onHome;
  const _EndedView({required this.duration, required this.onHome});

  String? get _label {
    final d = duration;
    if (d == null) return null;
    if (d.inMinutes < 1) return "moins d'une minute";
    return '${d.inMinutes} min';
  }

  @override
  Widget build(BuildContext context) {
    final label = _label;
    return _sysUi(
      statusLight: false,
      nav: _surface,
      navLight: false,
      child: SafeArea(
        child: _Fill(
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 8),
            Center(
                child: Image.asset('$_assets/logo_sapphire.png',
                    height: 26, semanticLabel: 'SFAIT')),
            const Spacer(),
            const SizedBox(height: 16),
            const _ArtView(_Art.done, width: 200, height: 190),
            const SizedBox(height: 16),
            const _Headline('Assistance ', 'terminée', '',
                align: TextAlign.center),
            const SizedBox(height: 16),
            Text('Le partage de votre écran est arrêté. Merci de votre confiance !',
                textAlign: TextAlign.center,
                style: _ts(17, color: _muted, height: 1.55)),
            if (label != null) ...[
              const SizedBox(height: 20),
              Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const _Icon(_I.clock, size: 20, color: _sapphire),
                    const SizedBox(width: 10),
                    _RichLine([
                      const _Seg('Durée : '),
                      _Seg(label, bold: true),
                    ], style: _ts(15, color: _muted, height: 1.3)),
                  ]),
                ),
              ),
            ],
            const Spacer(),
            const SizedBox(height: 24),
            _Btn("Retour à l'accueil", onTap: onHome),
            const SizedBox(height: 12),
            const _Btn('Un souci ? Appeler SFAIT',
                icon: _I.phone,
                onTap: _callSupport,
                bg: Colors.transparent,
                fg: _sapphire,
                border: _sapphire,
                height: 56,
                fontSize: 17),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Informations, confidentialite, licences

class _InfoRow extends StatelessWidget {
  final String icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool isExternal;
  const _InfoRow(
      {required this.icon,
      required this.title,
      this.subtitle,
      this.onTap,
      this.isExternal = false});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(children: [
              _IconTile(icon, size: 38, iconSize: 20, radius: 12),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: _ts(16, weight: FontWeight.w500, height: 1.3)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style: _ts(13, color: _muted, height: 1.3)),
                  ],
                ),
              ),
              if (onTap != null)
                _Icon(isExternal ? _I.extLink : _I.chevron,
                    size: 20, color: _muted),
            ]),
          ),
        ),
      );
}

class _InfoGroup extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _InfoGroup(this.title, this.rows);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Text(title,
                style: _ts(13,
                    weight: FontWeight.w500,
                    color: _muted,
                    height: 1.4,
                    spacing: 0.52,
                    family: _tech)),
          ),
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: Column(children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0)
                  const Padding(
                    padding: EdgeInsets.only(left: 68),
                    child: Divider(height: 1, thickness: 1, color: _hairline),
                  ),
                rows[i],
              ],
            ]),
          ),
        ],
      );
}

class _InfoScreen extends StatefulWidget {
  const _InfoScreen();

  @override
  State<_InfoScreen> createState() => _InfoScreenState();
}

class _InfoScreenState extends State<_InfoScreen> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = info.version);
    }).catchError((_) {});
  }

  void _showPermissions() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      barrierColor: const Color(0x990C0C3D),
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _styled(SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Autorisations',
                  style: _ts(24, weight: FontWeight.w600, height: 1.25)),
              const SizedBox(height: 16),
              const _PermissionCards(),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => AndroidPermissionManager.startAction(
                    kActionApplicationDetailsSettings),
                child: Text('Ouvrir les réglages Android',
                    style: _ts(15, weight: FontWeight.w500, color: _sapphire)),
              ),
            ],
          ),
        ),
      )),
    );
  }

  void _showLicenses() {
    _push(
      context,
      LicensePage(
        applicationName: 'SFAIT Remote Assistant',
        applicationVersion: _version,
        applicationIcon: Padding(
          padding: const EdgeInsets.all(12),
          child: Image.asset('$_assets/logo_sapphire.png', height: 28),
        ),
        applicationLegalese:
            '© SFAIT\nBasée sur RustDesk, logiciel libre sous licence AGPL-3.0.',
      ),
    );
  }

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: Scaffold(
          backgroundColor: _surface,
          body: SafeArea(
            child: _Fill(
              padding: const EdgeInsets.all(20),
              children: [
                Row(children: [
                  _Round(_I.arrowLeft,
                      bg: Colors.white,
                      fg: _navy,
                      label: 'Retour',
                      onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  Text('Informations',
                      style: _ts(24, weight: FontWeight.w600, height: 1.2)),
                ]),
                const SizedBox(height: 20),
                _InfoGroup('AIDE', [
                  _InfoRow(
                      icon: _I.play,
                      title: 'Revoir la présentation',
                      onTap: () => _replayTutorial(context)),
                  const _InfoRow(
                      icon: _I.phone,
                      title: 'Appeler SFAIT',
                      subtitle: _supportPhoneDisplay,
                      onTap: _callSupport),
                  const _InfoRow(
                      icon: _I.mail,
                      title: 'Écrire à SFAIT',
                      subtitle: _supportMail,
                      onTap: _writeSupport),
                ]),
                const SizedBox(height: 18),
                _InfoGroup('CONFIDENTIALITÉ ET CONDITIONS', [
                  _InfoRow(
                      icon: _I.shield,
                      title: 'Politique de confidentialité',
                      onTap: () => _push(context, const _LegalScreen())),
                  const _InfoRow(
                      icon: _I.file,
                      title: "Conditions d'utilisation",
                      isExternal: true,
                      onTap: _openTerms),
                  _InfoRow(
                      icon: _I.lock,
                      title: 'Autorisations',
                      subtitle: 'Notifications, main de guidage',
                      onTap: _showPermissions),
                ]),
                const SizedBox(height: 18),
                _InfoGroup('À PROPOS', [
                  _InfoRow(
                      icon: _I.code,
                      title: 'Licences open source',
                      subtitle: 'Basée sur RustDesk (AGPL-3.0)',
                      onTap: _showLicenses),
                  _InfoRow(
                      icon: _I.info,
                      title: 'Version',
                      subtitle: _version.isEmpty ? '…' : _version),
                ]),
                const Spacer(),
                const SizedBox(height: 24),
                Center(
                    child: Image.asset('$_assets/logo_sapphire.png',
                        height: 22, semanticLabel: 'SFAIT')),
                const SizedBox(height: 6),
                Text('© SFAIT. Tous droits réservés.',
                    textAlign: TextAlign.center,
                    style: _ts(12, weight: FontWeight.w300, color: _muted)),
              ],
            ),
          ),
        ),
      );
}

/// Resume de la politique de confidentialite, dans l'app (exige par Google
/// Play), avec le lien vers la version complete.
class _LegalScreen extends StatelessWidget {
  const _LegalScreen();

  Widget _card(String icon, String title, Widget text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
            color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconTile(icon, size: 38, iconSize: 20, radius: 12),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: _ts(16, weight: FontWeight.w600, height: 1.3)),
                  const SizedBox(height: 3),
                  text,
                ],
              ),
            ),
          ],
        ),
      );

  Widget _text(String s) => Text(s, style: _ts(14, color: _muted));

  @override
  Widget build(BuildContext context) => _sysUi(
        statusLight: false,
        nav: _surface,
        navLight: false,
        child: Scaffold(
          backgroundColor: _surface,
          body: SafeArea(
            child: _Fill(
              padding: const EdgeInsets.all(20),
              children: [
                Row(children: [
                  _Round(_I.arrowLeft,
                      bg: Colors.white,
                      fg: _navy,
                      label: 'Retour',
                      onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Politique de confidentialité',
                        style: _ts(22, weight: FontWeight.w600, height: 1.25)),
                  ),
                ]),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 4),
                  child: _Eyebrow("L'ESSENTIEL"),
                ),
                const SizedBox(height: 10),
                _card(
                    _I.smartphone,
                    'Ce qui est utilisé',
                    _text(
                        "L'image de votre écran pendant la session, un identifiant technique de l'appareil et l'adresse IP pour établir la connexion.")),
                const SizedBox(height: 10),
                _card(
                    _I.headset,
                    'Pourquoi',
                    _text(
                        'Uniquement pour que votre technicien SFAIT puisse vous aider à distance, avec votre accord.')),
                const SizedBox(height: 10),
                _card(
                    _I.lock,
                    'Sécurité et conservation',
                    _text(
                        "Connexion chiffrée via les serveurs de SFAIT. L'image de l'écran n'est ni enregistrée ni conservée.")),
                const SizedBox(height: 10),
                _card(
                    _I.userCheck,
                    'Pas de publicité, pas de revente',
                    _text(
                        "Aucune donnée n'est vendue ni partagée à des fins commerciales.")),
                const SizedBox(height: 10),
                _card(
                    _I.mail,
                    'Vos droits',
                    _RichLine(const [
                      _Seg('Accès, effacement, question : écrivez à '),
                      _Seg(_supportMail, onTap: _writeSupport),
                      _Seg('.'),
                    ], style: _ts(14, color: _muted))),
                const Spacer(),
                const SizedBox(height: 20),
                const _Btn('Lire la politique complète',
                    icon: _I.extLink,
                    iconAfter: true,
                    onTap: _openPrivacy,
                    height: 56,
                    fontSize: 17),
              ],
            ),
          ),
        ),
      );
}

void _openPrivacy() => _openUrl(_privacyUrl);
