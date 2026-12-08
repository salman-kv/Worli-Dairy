import 'package:flutter/material.dart';

/// Loading placeholders: a soft highlight sweeps over grey shapes (shimmer),
/// then the real content cross-fades in. No packages needed.

/// Sweeps a soft highlight over every [ShimmerBox], [ShimmerLine] and
/// [ShimmerCircle] inside [child]. Use [dark] on the rider's navy theme.
/// With "reduce motion" switched on the shapes stay still.
class Shimmer extends StatefulWidget {
  final Widget child;
  final bool dark;
  const Shimmer({super.key, required this.child, this.dark = false});

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  static const _lightBase = Color(0xFFE9E7EE);
  static const _lightHighlight = Color(0xFFF8F7FA);
  static const _darkBase = Color(0xFF222C6B);
  static const _darkHighlight = Color(0xFF37428F);

  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Shader _shader(Rect bounds) {
    final base = widget.dark ? _darkBase : _lightBase;
    final highlight = widget.dark ? _darkHighlight : _lightHighlight;
    // A band 60% as wide as the area, moving from just left of it to just right of it.
    final band = bounds.width * 0.6;
    final left = bounds.left - band + _controller.value * (bounds.width + band);
    return LinearGradient(
      begin: const Alignment(-1, -0.3),
      end: const Alignment(1, 0.3),
      colors: [base, highlight, base],
    ).createShader(Rect.fromLTWH(left, bounds.top, band, bounds.height));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) => ShaderMask(blendMode: BlendMode.srcATop, shaderCallback: _shader, child: child),
    );
  }
}

/// A rounded rectangle placeholder. Must sit inside a [Shimmer].
class ShimmerBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  const ShimmerBox({super.key, this.width, this.height = 16, this.radius = 12});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: height,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(radius)),
      );
}

/// A line of text placeholder (full width unless [width] is given).
class ShimmerLine extends StatelessWidget {
  final double? width;
  final double height;
  const ShimmerLine({super.key, this.width, this.height = 12});

  @override
  Widget build(BuildContext context) => ShimmerBox(width: width, height: height, radius: height / 2);
}

/// A round placeholder for avatars and icon badges.
class ShimmerCircle extends StatelessWidget {
  final double size;
  const ShimmerCircle({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
      );
}

/// A real card (so its edge and colour match the app) holding shimmering shapes.
class ShimmerCard extends StatelessWidget {
  final Widget child;
  final bool dark;
  final EdgeInsets padding;
  const ShimmerCard({super.key, required this.child, this.dark = false, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) =>
      Card(child: Padding(padding: padding, child: Shimmer(dark: dark, child: child)));
}

/// Cross-fades from a skeleton to the real content (300 ms) while keeping the
/// area the same size, so nothing jumps when the loading flag flips.
class LoadSwitcher extends StatelessWidget {
  final bool loading;
  final Widget skeleton;
  final WidgetBuilder builder;
  const LoadSwitcher({super.key, required this.loading, required this.skeleton, required this.builder});

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.expand,
        children: [...previous, ?current],
      ),
      child: loading
          ? KeyedSubtree(key: const ValueKey('loading'), child: skeleton)
          : KeyedSubtree(key: const ValueKey('content'), child: builder(context)),
    );
  }
}

/// A small spinner for buttons. It takes the button's text colour.
class ButtonSpinner extends StatelessWidget {
  final double size;
  const ButtonSpinner({super.key, this.size = 20});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CircularProgressIndicator(strokeWidth: size / 8, color: IconTheme.of(context).color),
      );
}

/// The child of a button that can be busy: [icon] (optional) and [label] when
/// idle, a spinner and [busyLabel] while busy. Both versions are laid out all
/// the time, so the button never changes width when it starts or stops.
class BusyLabel extends StatelessWidget {
  final bool busy;
  final String label;
  final String? busyLabel;
  final IconData? icon;
  final double iconSize;
  const BusyLabel({super.key, required this.busy, required this.label, this.busyLabel, this.icon, this.iconSize = 20});

  Widget _row(Widget leading, String text) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [leading, const SizedBox(width: 10), Flexible(child: Text(text, textAlign: TextAlign.center))],
      );

  @override
  Widget build(BuildContext context) {
    const fade = Duration(milliseconds: 150);
    final idle = icon == null ? Text(label, textAlign: TextAlign.center) : _row(Icon(icon, size: iconSize), label);
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          excluding: busy,
          child: AnimatedOpacity(opacity: busy ? 0 : 1, duration: fade, child: idle),
        ),
        ExcludeSemantics(
          excluding: !busy,
          child: AnimatedOpacity(
            opacity: busy ? 1 : 0,
            duration: fade,
            child: _row(ButtonSpinner(size: iconSize), busyLabel ?? label),
          ),
        ),
      ],
    );
  }
}

/// An asset image that shows a shimmer until its first frame is ready, then
/// fades in. Images already in memory appear at once.
class FadeInAsset extends StatelessWidget {
  final String asset;
  final double? width;
  final double? height;
  final BoxFit fit;
  const FadeInAsset(this.asset, {super.key, this.width, this.height, this.fit = BoxFit.cover});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: fit,
      frameBuilder: (context, image, frame, loadedAtOnce) {
        if (loadedAtOnce) return image;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            if (frame == null) const Positioned.fill(child: Shimmer(child: ColoredBox(color: Colors.white))),
            AnimatedOpacity(opacity: frame == null ? 0 : 1, duration: const Duration(milliseconds: 300), child: image),
          ],
        );
      },
    );
  }
}
