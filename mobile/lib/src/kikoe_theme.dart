// Shared design tokens and building blocks for the Kikoe app.
//
// v4.4 visual world: a warm studio at night. Deep warm-ink surfaces, the
// coral of the app icon, and one signature motif everywhere sound is shown:
// a living waveform (the mark in the logo is sound leaving a point).
// Tokens follow three layers: primitive values, semantic roles and component
// constants. Motion helpers respect the platform reduced-motion setting.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

// Primitive colors.
const kBrand = Color(0xFFFF7A5C); // accent for text and icons on dark surfaces
const kBrand2 = Color(0xFFFFB25C); // amber end of the brand gradient
const kOnBrand = Color(
  0xFF201005,
); // ink text on the bright brand gradient (4.8:1 or better on every stop)
const kBrandFill = Color(0xFFC93B22); // button fill, paired with white text
const kBrandSoft = Color(0x26FF7A5C);
const kBrandSoftStrong = Color(0x3DFF7A5C);
const kBg = Color(0xFF100E0C);
const kSurface = Color(0xFF1B1714);
const kSurface2 = Color(0xFF27211D);
const kSurface3 = Color(0xFF3A322C);
const kHairline = Color(0x26FFFFFF); // subtle warm-white border on any surface
const kText = Color(0xFFF7F2EA);
const kDim = Color(0xFFABA29A);
const kOk = Color(0xFF6FCF97);
const kWarning = Color(0xFFE8C46A);
const kDanger = Color(0xFFE87070);

/// Coral to amber. Used where Kikoe acts: the primary button, progress at
/// full strength, and the live waveform while a job runs.
const kBrandGradient = LinearGradient(
  begin: Alignment.centerLeft,
  end: Alignment.centerRight,
  colors: [Color(0xFFE8492D), Color(0xFFFF8A5C), kBrand2],
);

/// Faint top glow for hero surfaces (pick card, drop hint).
const kGlowGradient = RadialGradient(
  center: Alignment(0, -1.1),
  radius: 1.5,
  colors: [kBrandSoftStrong, Color(0x00FF7A5C)],
);

// Spacing scale.
const kSpaceXs = 4.0;
const kSpaceSm = 8.0;
const kSpaceMd = 12.0;
const kSpaceLg = 16.0;
const kSpaceXl = 24.0;
const kSpaceXxl = 32.0;

// Radius scale. Interactive shapes are pill or generously rounded; hairline
// borders separate surfaces instead of shadows.
const kRadiusSm = 8.0;
const kRadiusMd = 12.0;
const kRadiusLg = 20.0;
const kRadiusXl = 28.0;
const kRadiusPill = 999.0;
const kCardRadius = kRadiusLg;

// Motion scale. Exits are shorter than enters.
const kMotionFast = Duration(milliseconds: 120);
const kMotionEnter = Duration(milliseconds: 240);
const kMotionExit = Duration(milliseconds: 160);
const kMotionPage = Duration(milliseconds: 340);
const kCurveOut = Curves.easeOutCubic;
const kCurveInOut = Curves.easeInOutCubic;
const kCurveSpring = Curves.easeOutBack;

/// The app theme. One definition keeps both apps on the same tokens instead
/// of repeating ad-hoc ThemeData overrides at each MaterialApp.
ThemeData kikoeTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: kBg,
    colorScheme: const ColorScheme.dark(
      primary: kBrand,
      onPrimary: kText,
      secondary: kBrand2,
      onSecondary: kText,
      surface: kSurface,
      surfaceContainer: kSurface2,
      onSurface: kText,
      error: kDanger,
      outline: kSurface3,
    ),
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w800,
        color: kText,
        letterSpacing: -0.3,
      ),
      titleLarge: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: kText,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        color: kText,
      ),
      bodyMedium: TextStyle(fontSize: 14, color: kText, height: 1.45),
      bodySmall: TextStyle(fontSize: 12, color: kDim, height: 1.4),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: kText,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: kDim,
        letterSpacing: 1.2,
      ),
    ),
    // Caret and selection follow the palette instead of the platform default.
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: kBrand,
      selectionColor: kBrandSoft,
      selectionHandleColor: kBrand,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: kBrand,
      linearTrackColor: kSurface2,
      linearMinHeight: 6,
      strokeWidth: 3,
    ),
    cardTheme: CardThemeData(
      color: kSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: const BorderSide(color: kHairline),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: kBg,
      foregroundColor: kText,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: kText,
        letterSpacing: -0.2,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: kSurface3,
      contentTextStyle: const TextStyle(color: kText, fontSize: 13),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusPill),
      ),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: kSurface3,
        borderRadius: BorderRadius.circular(kRadiusSm),
      ),
      textStyle: const TextStyle(color: kText, fontSize: 12),
    ),
    dividerTheme: const DividerThemeData(
      color: kHairline,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: kSurface2,
      hintStyle: const TextStyle(color: kDim, fontSize: 12),
      labelStyle: const TextStyle(color: kDim, fontSize: 12),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: const BorderSide(color: kBrand, width: 1.4),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(kRadiusMd),
        borderSide: const BorderSide(color: kHairline),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? Colors.white : kDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? kBrandFill : kSurface3,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: kSurface2,
      selectedColor: kBrandSoftStrong,
      secondarySelectedColor: kBrandSoftStrong,
      labelStyle: const TextStyle(fontSize: 12, color: kText),
      secondaryLabelStyle: const TextStyle(fontSize: 12, color: kText),
      side: const BorderSide(color: kHairline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusPill),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: kSurface2,
        selectedBackgroundColor: kBrandSoftStrong,
        foregroundColor: kDim,
        selectedForegroundColor: kText,
        side: const BorderSide(color: kHairline),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(kRadiusPill),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: kSurface,
      elevation: 0,
      height: 76,
      indicatorColor: kBrandSoft,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? kBrand : kDim,
          size: 24,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? kText : kDim,
        ),
      ),
    ),
    navigationRailTheme: const NavigationRailThemeData(
      backgroundColor: kSurface,
      indicatorColor: kBrandSoft,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: kSurface2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kRadiusXl),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: kSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusXl)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBrandFill,
        foregroundColor: Colors.white,
        minimumSize: const Size(48, 52),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: kText,
        side: const BorderSide(color: kSurface3),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kBrand,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
        shape: const StadiumBorder(),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: kText),
    ),
    scrollbarTheme: ScrollbarThemeData(
      thumbColor: const WidgetStatePropertyAll(kSurface3),
      thickness: const WidgetStatePropertyAll(6),
      radius: const Radius.circular(kRadiusPill),
    ),
    listTileTheme: const ListTileThemeData(iconColor: kBrand, textColor: kText),
    tabBarTheme: const TabBarThemeData(
      labelColor: kText,
      unselectedLabelColor: kDim,
      indicatorColor: kBrand,
      dividerColor: kHairline,
    ),
  );
}

/// True when motion should be skipped entirely.
bool kMotionAllowed(BuildContext context) =>
    !MediaQuery.of(context).disableAnimations;

/// Returns the duration or zero when reduced motion is requested.
Duration kMotion(BuildContext context, Duration duration) =>
    kMotionAllowed(context) ? duration : Duration.zero;

/// Fades, rises and settles its child when [id] changes. When the platform
/// requests reduced motion the child appears instantly instead.
class MotionBox extends StatelessWidget {
  const MotionBox({super.key, required this.id, required this.child});

  final Object id;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: kMotion(context, kMotionEnter),
      reverseDuration: kMotion(context, kMotionExit),
      switchInCurve: kCurveOut,
      switchOutCurve: kCurveOut,
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey(id), child: child),
    );
  }
}

/// One-shot entrance: fades and rises a short distance. [index] staggers a
/// group of sections on first build without animating later rebuilds.
class RiseIn extends StatefulWidget {
  const RiseIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _curved = CurvedAnimation(parent: _controller, curve: kCurveOut);
    final delay = Duration(milliseconds: math.min(widget.index, 6) * 60);
    _delayTimer = Timer(delay, () {
      if (mounted) _controller.animateTo(1, curve: kCurveOut);
    });
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kMotionAllowed(context)) return widget.child;
    final curved = _curved;
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.06),
          end: Offset.zero,
        ).animate(curved),
        child: widget.child,
      ),
    );
  }
}

/// The signature motif: a sound waveform. Bars breathe while [playing] is
/// true and freeze under reduced motion. When [progress] is below 1, bars
/// before the playhead take the brand gradient color and the rest stay dim,
/// which reads as both a waveform and a progress bar at once.
class WaveformBars extends StatefulWidget {
  const WaveformBars({
    super.key,
    this.bars = 28,
    this.height = 48,
    this.width,
    this.playing = true,
    this.progress,
    this.barWidth = 4,
  });

  final int bars;
  final double height;
  final double? width;
  final bool playing;
  final double? progress;
  final double barWidth;

  @override
  State<WaveformBars> createState() => _WaveformBarsState();
}

class _WaveformBarsState extends State<WaveformBars>
    with SingleTickerProviderStateMixin {
  AnimationController? _controller;

  // The ticker runs only while motion is allowed, so reduced-motion users
  // pay no per-frame repaint cost. Started in didChangeDependencies because
  // that is the first safe point to read MediaQuery.
  void _syncTicker() {
    final want = widget.playing && kMotionAllowed(context);
    if (want && _controller == null) {
      _controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1600),
      )..repeat();
    } else if (!want && _controller != null) {
      _controller!.dispose();
      _controller = null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(WaveformBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.playing != widget.playing) _syncTicker();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Bounded contexts (cards, queue tiles) stretch the waveform to the
        // available width; unbounded ones (header row) keep the intrinsic
        // width. Either way it can never overflow its parent.
        final width =
            widget.width ??
            (constraints.hasBoundedWidth
                ? constraints.maxWidth
                : widget.bars * (widget.barWidth + 4));
        return AnimatedBuilder(
          animation: _controller ?? const _NullAnimation(),
          builder: (context, _) {
            final phase = (_controller?.value ?? 0) * math.pi * 2;
            return CustomPaint(
              size: Size(width, widget.height),
              painter: _WaveformPainter(
                bars: widget.bars,
                barWidth: widget.barWidth,
                phase: phase,
                progress: widget.progress,
              ),
            );
          },
        );
      },
    );
  }
}

class _NullAnimation extends Animation<double> {
  const _NullAnimation();

  @override
  double get value => 0;

  @override
  AnimationStatus get status => AnimationStatus.dismissed;

  @override
  void addListener(VoidCallback listener) {}

  @override
  void addStatusListener(AnimationStatusListener listener) {}

  @override
  void removeListener(VoidCallback listener) {}

  @override
  void removeStatusListener(AnimationStatusListener listener) {}

  @override
  bool get isDismissed => true;

  @override
  bool get isCompleted => false;
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.bars,
    required this.barWidth,
    required this.phase,
    required this.progress,
  });

  final int bars;
  final double barWidth;
  final double phase;
  final double? progress;

  // Deterministic pseudo-random envelope so every waveform looks composed,
  // not sampled. Mirrors the logo's arcs: tall at the edges, calm center.
  double _factor(int i) {
    final base =
        0.28 +
        0.72 *
            math.pow(math.sin(math.pi * (i + 0.5) / bars), 1.4) *
            (0.55 + 0.45 * math.sin(i * 1.35 + phase).abs());
    return base.clamp(0.08, 1.0);
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Bars shrink to fit narrow widths instead of overflowing.
    final step = size.width / bars;
    final effBarWidth = math.min(barWidth, step * 0.7);
    final topY = 0.0;
    for (var i = 0; i < bars; i++) {
      final h = size.height * _factor(i);
      final played = progress == null || (i + 0.5) / bars <= progress!;
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = played ? kBrand : kSurface3;
      if (progress != null && played) {
        paint.color = Color.lerp(kBrand, kBrand2, i / bars) ?? kBrand;
      }
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(
          i * step + (step - effBarWidth) / 2,
          topY + (size.height - h) / 2,
          effBarWidth,
          h,
        ),
        Radius.circular(effBarWidth / 2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.phase != phase || old.progress != progress || old.bars != bars;
}

/// Primary action with the brand gradient and a soft warm shadow. Disabled
/// state is a quiet surface so an unavailable action reads as unavailable,
/// not as a broken gradient.
class BrandGradientButton extends StatelessWidget {
  const BrandGradientButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    // InkWell provides the button semantics and keyboard focus; wrapping it
    // in another Semantics(button) would announce the control twice.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(kRadiusPill),
        focusColor: kBrandSoft,
        onTap: onPressed,
        child: Ink(
          height: 56,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(kRadiusPill),
            gradient: enabled ? kBrandGradient : null,
            color: enabled ? null : kSurface2,
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: kBrandFill.withValues(alpha: 0.35),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: enabled ? kOnBrand : kDim, size: 22),
              const SizedBox(width: kSpaceSm),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: enabled ? kOnBrand : kDim,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small pill with a status dot. Used for the offline promise in headers.
class StatusPill extends StatelessWidget {
  const StatusPill({super.key, required this.text, this.color = kOk});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: kSpaceMd, vertical: 6),
      decoration: BoxDecoration(
        color: kSurface2,
        borderRadius: BorderRadius.circular(kRadiusPill),
        border: Border.all(color: kHairline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: kSpaceSm),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: kText,
            ),
          ),
        ],
      ),
    );
  }
}

/// Three-step progress: completed steps get a check, the current step a
/// gradient disc, upcoming steps a quiet outline. Connected by a hairline.
class KikoeStepStrip extends StatelessWidget {
  const KikoeStepStrip({
    super.key,
    required this.current,
    required this.labels,
    this.semanticsLabel,
  });

  final int current;
  final List<String> labels;

  /// Localized announcement. Callers pass it through their translation layer
  /// so screen readers hear the UI language, not hardcoded English.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label:
          semanticsLabel ??
          'Step ${current + 1} of ${labels.length}: ${labels[current]}',
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0)
              Expanded(
                child: Container(
                  height: 2,
                  margin: const EdgeInsets.only(bottom: 22),
                  decoration: BoxDecoration(
                    color: i <= current ? kBrandFill : kSurface2,
                    borderRadius: BorderRadius.circular(kRadiusPill),
                  ),
                ),
              ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: kMotion(context, kMotionEnter),
                  curve: kCurveOut,
                  width: i == current ? 32 : 28,
                  height: i == current ? 32 : 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: i == current ? kBrandGradient : null,
                    color: i < current
                        ? kBrandFill
                        : i == current
                        ? null
                        : kSurface2,
                    shape: BoxShape.circle,
                    border: i > current ? Border.all(color: kHairline) : null,
                  ),
                  child: i < current
                      ? const Icon(Icons.check, size: 15, color: Colors.white)
                      : Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: i == current ? kOnBrand : kDim,
                          ),
                        ),
                ),
                const SizedBox(height: kSpaceXs),
                SizedBox(
                  width: 92,
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      color: i == current ? kText : kDim,
                      fontWeight: i == current
                          ? FontWeight.w700
                          : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Bordered surface used for every section in the app. Separation comes from
/// a hairline border and tone, not elevation.
class SectionCard extends StatelessWidget {
  const SectionCard({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: kSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: const BorderSide(color: kHairline),
      ),
      child: Padding(
        padding: padding ?? const EdgeInsets.all(kSpaceLg),
        child: child,
      ),
    );
  }
}

/// Small caps section label.
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: kSpaceSm),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          letterSpacing: 1.4,
          color: kDim,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// A tappable row used on the About and FAQ-adjacent screens. The icon sits
/// in a soft tinted square so rows read as one family at a glance.
class LinkTile extends StatelessWidget {
  const LinkTile({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(kRadiusMd),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: kSpaceSm,
              vertical: kSpaceMd,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: kBrandSoft,
                    borderRadius: BorderRadius.circular(kRadiusMd),
                  ),
                  child: Icon(icon, color: kBrand, size: 20),
                ),
                const SizedBox(width: kSpaceLg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: kText,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: const TextStyle(fontSize: 12, color: kDim),
                        ),
                    ],
                  ),
                ),
                trailing ??
                    const Icon(Icons.chevron_right, color: kDim, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Divider that matches the surface palette.
class SoftDivider extends StatelessWidget {
  const SoftDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: kHairline);
  }
}
