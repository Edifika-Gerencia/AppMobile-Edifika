import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

enum AppTopBannerTone { warning, info }

/// Banner in-app tipo notificación: entra deslizándose desde arriba, sobre el contenido.
///
/// - Se cierra solo tras [duration] (4,5 s por defecto) o al deslizarlo hacia arriba.
/// - Al tocarlo ejecuta [onTap] y se cierra.
/// - Solo hay uno visible a la vez: mostrar otro reemplaza al anterior.
///
/// No es una notificación del sistema: vive en el `Overlay` raíz de la app, así que se
/// ve aunque se navegue a otra pantalla.
class AppTopBanner {
  AppTopBanner._();

  static OverlayEntry? _current;

  static const _warningColor = Color(0xFF9A5B00);
  static const _warningContainer = Color(0xFFFFF4E0);

  /// Muestra el banner. Devuelve una función para cerrarlo antes de tiempo.
  static VoidCallback show(
    BuildContext context, {
    required String title,
    String? message,
    AppTopBannerTone tone = AppTopBannerTone.warning,
    IconData? icon,
    VoidCallback? onTap,
    Duration duration = const Duration(milliseconds: 4500),
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return () {};
    return showOn(overlay, title: title, message: message, tone: tone, icon: icon, onTap: onTap, duration: duration);
  }

  /// Igual que [show] pero sobre un [OverlayState] concreto (p. ej. el del Navigator raíz,
  /// cuando quien avisa no está dentro de una pantalla).
  static VoidCallback showOn(
    OverlayState overlay, {
    required String title,
    String? message,
    AppTopBannerTone tone = AppTopBannerTone.warning,
    IconData? icon,
    VoidCallback? onTap,
    Duration duration = const Duration(milliseconds: 4500),
  }) {
    hide();
    late final OverlayEntry entry;
    final key = GlobalKey<_BannerState>();
    entry = OverlayEntry(
      builder: (_) => _Banner(
        key: key,
        title: title,
        message: message,
        tone: tone,
        icon: icon ?? (tone == AppTopBannerTone.warning ? Icons.warning_amber_rounded : Icons.notifications_active_outlined),
        duration: duration,
        onTap: onTap,
        onDismissed: () {
          if (entry.mounted) entry.remove();
          if (identical(_current, entry)) _current = null;
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
    return () => key.currentState?.dismiss();
  }

  /// Quita el banner visible (sin animación).
  static void hide() {
    final entry = _current;
    _current = null;
    if (entry != null && entry.mounted) entry.remove();
  }

  /// Para tests: ¿hay un banner visible?
  static bool get isShowing => _current?.mounted ?? false;
}

class _Banner extends StatefulWidget {
  const _Banner({
    super.key,
    required this.title,
    required this.message,
    required this.tone,
    required this.icon,
    required this.duration,
    required this.onTap,
    required this.onDismissed,
  });

  final String title;
  final String? message;
  final AppTopBannerTone tone;
  final IconData icon;
  final Duration duration;
  final VoidCallback? onTap;
  final VoidCallback onDismissed;

  @override
  State<_Banner> createState() => _BannerState();
}

class _BannerState extends State<_Banner> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 280), reverseDuration: const Duration(milliseconds: 200));
  late final Animation<Offset> _slide =
      Tween(begin: const Offset(0, -1.3), end: Offset.zero).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
  Timer? _timer;
  double _drag = 0;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(widget.duration, dismiss);
  }

  Future<void> dismiss() async {
    if (_closing || !mounted) return;
    _closing = true;
    _timer?.cancel();
    await _controller.reverse();
    widget.onDismissed();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final warning = widget.tone == AppTopBannerTone.warning;
    final fg = warning ? AppTopBanner._warningColor : AppColors.primary;
    final bg = warning ? AppTopBanner._warningContainer : AppColors.primaryContainer;
    final textTheme = Theme.of(context).textTheme;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: SlideTransition(
          position: _slide,
          child: Transform.translate(
            offset: Offset(0, _drag),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.md, AppSpacing.sm, AppSpacing.md, 0),
              child: Semantics(
                liveRegion: true,
                container: true,
                label: [widget.title, if (widget.message != null) widget.message!].join('. '),
                child: GestureDetector(
                  onTap: () {
                    widget.onTap?.call();
                    dismiss();
                  },
                  onVerticalDragUpdate: (d) => setState(() => _drag = (_drag + d.delta.dy).clamp(-120.0, 0.0)),
                  onVerticalDragEnd: (d) {
                    if (_drag < -24 || (d.primaryVelocity ?? 0) < -300) {
                      dismiss();
                    } else {
                      setState(() => _drag = 0);
                    }
                  },
                  child: Material(
                    key: const ValueKey('app-top-banner'),
                    color: bg,
                    elevation: 6,
                    shadowColor: Colors.black26,
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.card),
                        border: Border(left: BorderSide(color: fg, width: 4)),
                      ),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(widget.icon, color: fg),
                          const SizedBox(width: AppSpacing.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(widget.title,
                                    style: textTheme.titleSmall?.copyWith(color: fg, fontWeight: FontWeight.w700)),
                                if (widget.message != null) ...[
                                  const SizedBox(height: 2),
                                  Text(widget.message!, style: textTheme.bodySmall?.copyWith(color: AppColors.onSurface)),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
