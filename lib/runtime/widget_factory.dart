import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_svg/flutter_svg.dart';

typedef WidgetBuilderFn = Widget Function(Map<String, dynamic> json);

/// ============================
/// Entry
/// ============================

Widget buildWidget(dynamic json) {
  if (json is! Map<String, dynamic>) {
    return const SizedBox.shrink();
  }

  final type = json['type'];
  if (type is! String) {
    return _error('Missing widget type');
  }

  final builder = widgetRegistry[type];
  if (builder == null) {
    return _error('Unsupported widget: $type');
  }

  return builder(json);
}

List<Widget> buildChildren(dynamic value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().map(buildWidget).toList();
}

List<Widget> buildChildrenWithGap(dynamic value, double gap,
    {bool horizontal = true}) {
  final children = buildChildren(value);
  if (children.isEmpty || gap == 0) return children;

  final withGaps = <Widget>[];
  for (int i = 0; i < children.length; i++) {
    withGaps.add(children[i]);
    if (i < children.length - 1) {
      withGaps.add(
        horizontal ? SizedBox(width: gap) : SizedBox(height: gap),
      );
    }
  }
  return withGaps;
}

/// ============================
/// Registry
/// ============================

final Map<String, WidgetBuilderFn> widgetRegistry = {
  'App': buildApp,
  'Screen': buildScreen,
  'Section': buildSection,
  'Column': buildColumn,
  'Row': buildRow,
  'Stack': buildStack,
  'Positioned': buildPositioned,
  'Container': buildContainer,
  'Card': buildCard,
  'Metric': buildMetric,
  'Text': buildText,
  'Image': buildImage,
  'Icon': buildIcon,
  'SvgIcon': buildSvgIcon,
  'Spacer': buildSpacer,
  'PrimaryButton': buildPrimaryButton,
  'TextButton': buildTextButton,
  'ProgressRing': buildProgressRing,
};

/// ============================
/// Root Widgets
/// ============================

Widget buildApp(Map<String, dynamic> json) {
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: json['fontFamily'], // Global font support
      scaffoldBackgroundColor: _color(json['background']) ?? Colors.white,
    ),
    home: buildWidget(json['screen']),
  );
}

Widget buildScreen(Map<String, dynamic> json) {
  Widget body;

  // Check if stack layout is requested
  if (json['layout'] == 'stack') {
    // Stack layout - no scrolling, no safe area, no padding
    body = Stack(
      fit: StackFit.expand,
      children: buildChildren(json['children']),
    );
  } else {
    // Default: Column layout with scroll and safe area
    body = SafeArea(
      child: SingleChildScrollView(
        padding: _edgeInsets(json['padding']) ?? const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment:
              _alignment(json['alignment']) ?? CrossAxisAlignment.start,
          children: buildChildren(json['children']),
        ),
      ),
    );
  }

  // Support for Background Image
  if (json['backgroundImage'] != null) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.network(
            json['backgroundImage'],
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) {
              return Container(
                color: Colors.grey[300],
                child: const Center(
                  child: Icon(Icons.broken_image, size: 64, color: Colors.grey),
                ),
              );
            },
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                color: Colors.grey[200],
                child: const Center(child: CircularProgressIndicator()),
              );
            },
          ),
          // Gradient overlay for readability
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.1),
                  Colors.black.withValues(alpha: 0.6),
                ],
              ),
            ),
          ),
          body,
        ],
      ),
    );
  }

  return Scaffold(
    backgroundColor: _color(json['background']) ?? const Color(0xFFF6F7FB),
    body: body,
  );
}

/// ============================
/// Layout Primitives
/// ============================

Widget buildSection(Map<String, dynamic> json) {
  return Padding(
    padding: EdgeInsets.only(bottom: (json['bottom'] ?? 28).toDouble()),
    child: Column(
      crossAxisAlignment:
          _alignment(json['alignment']) ?? CrossAxisAlignment.start,
      children: buildChildren(json['children']),
    ),
  );
}

// NEW: Supports side-by-side layouts
Widget buildRow(Map<String, dynamic> json) {
  final gap = (json['gap'] as num?)?.toDouble() ?? 0;
  return Padding(
    padding: EdgeInsets.only(bottom: (json['bottom'] ?? 0).toDouble()),
    child: Row(
      mainAxisAlignment:
          _mainAlignment(json['mainAlignment']) ?? MainAxisAlignment.start,
      crossAxisAlignment:
          _alignment(json['crossAlignment']) ?? CrossAxisAlignment.center,
      children: gap > 0
          ? buildChildrenWithGap(json['children'], gap, horizontal: true)
          : buildChildren(json['children']),
    ),
  );
}

Widget buildCard(Map<String, dynamic> json) {
  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: _color(json['background']) ?? Colors.white,
      borderRadius: BorderRadius.circular(20),
      border:
          json['border'] != null
              ? Border.all(color: _color(json['border'])!, width: 1)
              : null,
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: 0.06),
          blurRadius: 24,
          offset: const Offset(0, 12),
        ),
      ],
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: buildChildren(json['children']),
    ),
  );
}

/// ============================
/// Content Widgets
/// ============================

Widget buildText(Map<String, dynamic> json) {
  final variant = json['variant'] ?? 'body';
  final color = _color(json['color']);

  TextStyle style;
  switch (variant) {
    case 'display': // New huge variant
      style = const TextStyle(fontSize: 48, fontWeight: FontWeight.bold);
      break;
    case 'title':
      style = const TextStyle(fontSize: 28, fontWeight: FontWeight.w700);
      break;
    case 'subtitle':
      style = const TextStyle(fontSize: 18, fontWeight: FontWeight.w600);
      break;
    case 'caption':
      style = const TextStyle(fontSize: 13, fontWeight: FontWeight.w500);
      break;
    default:
      style = const TextStyle(fontSize: 16, height: 1.5);
  }

  // Allow explicit overrides
  if (json['fontSize'] != null) {
    style = style.copyWith(fontSize: (json['fontSize'] as num).toDouble());
  }
  if (json['fontWeight'] != null) {
    style = style.copyWith(fontWeight: _fontWeight(json['fontWeight']));
  }

  // Apply Google Fonts if fontFamily is specified
  if (json['fontFamily'] != null) {
    final fontFamily = json['fontFamily'] as String;
    try {
      // Try to load Google Font
      // Convert to proper format: "Playfair Display" stays as is
      style = GoogleFonts.getFont(fontFamily, textStyle: style);
    } catch (e) {
      // Fallback to system font if Google Font fails
      style = style.copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: const ['Georgia', 'serif'],
      );
    }
  }

  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      json['value'] ?? '',
      textAlign: _textAlign(json['textAlign']),
      style: style.copyWith(color: color ?? style.color),
    ),
  );
}

// NEW: Image Widget
Widget buildImage(Map<String, dynamic> json) {
  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    height: (json['height'] as num?)?.toDouble(),
    width: (json['width'] as num?)?.toDouble() ?? double.infinity,
    child: ClipRRect(
      borderRadius: BorderRadius.circular((json['radius'] ?? 0).toDouble()),
      child: Image.network(
        json['url'] ?? '',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: Colors.grey[200],
            child: const Center(
              child: Icon(Icons.broken_image, color: Colors.grey),
            ),
          );
        },
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Container(
            color: Colors.grey[100],
            child: const Center(child: CircularProgressIndicator()),
          );
        },
      ),
    ),
  );
}

Widget buildMetric(Map<String, dynamic> json) {
  return Row(
    children: [
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              json['label'] ?? '',
              style: TextStyle(
                fontSize: 12,
                color: _color(json['labelColor']) ?? Colors.black54,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              json['value'] ?? '',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: _color(json['valueColor']) ?? Colors.black,
              ),
            ),
          ],
        ),
      ),
      if (json['progress'] != null)
        ProgressRing(value: (json['progress'] as num).toDouble()),
    ],
  );
}

Widget buildPrimaryButton(Map<String, dynamic> json) {
  // Create text style
  TextStyle textStyle = TextStyle(
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16,
    fontWeight: _fontWeight(json['fontWeight'] ?? 600),
    color: _color(json['labelColor']) ?? Colors.white,
  );

  // Apply Google Fonts if fontFamily is specified
  if (json['fontFamily'] != null) {
    final fontFamily = json['fontFamily'] as String;
    try {
      textStyle = GoogleFonts.getFont(fontFamily, textStyle: textStyle);
    } catch (e) {
      textStyle = textStyle.copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: const ['Georgia', 'serif'],
      );
    }
  }

  final button = ElevatedButton(
    style: ElevatedButton.styleFrom(
      padding:
          _edgeInsets(json['padding']) ??
          const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
      backgroundColor:
          _color(json['background']) ??
          _color(json['color']) ??
          const Color(0xFF5B6CFF),
      foregroundColor: _color(json['labelColor']) ?? Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          (json['radius'] as num?)?.toDouble() ?? 30,
        ),
      ),
      elevation: 0,
    ),
    onPressed: () {},
    child: Text(json['label'] ?? 'Continue', style: textStyle),
  );

  // If expanded is true (default), take full width
  if (json['expanded'] != false) {
    return SizedBox(width: double.infinity, child: button);
  }

  return button;
}

Widget buildSpacer(Map<String, dynamic> json) {
  final size = (json['size'] ?? 16).toDouble();
  // Fixed: Only set height (vertical spacing)
  return SizedBox(height: size);
}

Widget buildTextButton(Map<String, dynamic> json) {
  // Create text style
  TextStyle textStyle = TextStyle(
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16,
    fontWeight: _fontWeight(json['fontWeight'] ?? 600),
    color: _color(json['color']) ?? Colors.blue,
  );

  // Apply Google Fonts if fontFamily is specified
  if (json['fontFamily'] != null) {
    final fontFamily = json['fontFamily'] as String;
    try {
      textStyle = GoogleFonts.getFont(fontFamily, textStyle: textStyle);
    } catch (e) {
      textStyle = textStyle.copyWith(
        fontFamily: fontFamily,
        fontFamilyFallback: const ['Georgia', 'serif'],
      );
    }
  }

  final button = TextButton(
    style: TextButton.styleFrom(
      padding: _edgeInsets(json['padding']) ??
          const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      backgroundColor: _color(json['background']),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(
          (json['radius'] as num?)?.toDouble() ?? 8,
        ),
      ),
    ),
    onPressed: () {},
    child: Text(
      json['label'] ?? '',
      style: textStyle,
    ),
  );

  return button;
}

/// ============================
/// New Layout Widgets
/// ============================

Widget buildIcon(Map<String, dynamic> json) {
  return Icon(
    _getIconData(json['name']),
    size: (json['size'] as num?)?.toDouble() ?? 24,
    color: _color(json['color']) ?? Colors.white,
  );
}

Widget buildSvgIcon(Map<String, dynamic> json) {
  final size = (json['size'] as num?)?.toDouble() ?? 24;
  final color = _color(json['color']);

  // Support URL-based SVG
  if (json['url'] != null) {
    return SvgPicture.network(
      json['url'],
      width: size,
      height: size,
      colorFilter: color != null
          ? ColorFilter.mode(color, BlendMode.srcIn)
          : null,
    );
  }

  // Support path-based SVG
  if (json['path'] != null) {
    final colorHex = color != null
        ? '#${color.r.toInt().toRadixString(16).padLeft(2, '0')}${color.g.toInt().toRadixString(16).padLeft(2, '0')}${color.b.toInt().toRadixString(16).padLeft(2, '0')}'
        : '#FFFFFF';

    final svgString = '''
      <svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">
        <path d="${json['path']}" fill="$colorHex" />
      </svg>
    ''';

    return SvgPicture.string(
      svgString,
      width: size,
      height: size,
    );
  }

  // Fallback to empty container
  return SizedBox(width: size, height: size);
}

Widget buildStack(Map<String, dynamic> json) {
  return Stack(fit: StackFit.expand, children: buildChildren(json['children']));
}

Widget buildPositioned(Map<String, dynamic> json) {
  return Positioned(
    top: (json['top'] as num?)?.toDouble(),
    bottom: (json['bottom'] as num?)?.toDouble(),
    left: (json['left'] as num?)?.toDouble(),
    right: (json['right'] as num?)?.toDouble(),
    child: buildWidget(json['child']),
  );
}

Widget buildContainer(Map<String, dynamic> json) {
  return Container(
    padding: _edgeInsets(json['padding']),
    margin: _edgeInsets(json['margin']),
    width: (json['width'] as num?)?.toDouble(),
    height: (json['height'] as num?)?.toDouble(),
    decoration: BoxDecoration(
      color: _color(json['background']),
      borderRadius: _borderRadius(json['radius']),
      border:
          json['borderColor'] != null
              ? Border.all(color: _color(json['borderColor'])!, width: 1)
              : null,
    ),
    child: json['child'] != null ? buildWidget(json['child']) : null,
  );
}

Widget buildColumn(Map<String, dynamic> json) {
  final gap = (json['gap'] as num?)?.toDouble() ?? 0;
  return Column(
    crossAxisAlignment:
        _alignment(json['alignment']) ?? CrossAxisAlignment.start,
    mainAxisAlignment:
        _mainAlignment(json['mainAlignment']) ?? MainAxisAlignment.start,
    mainAxisSize: json['shrink'] == true ? MainAxisSize.min : MainAxisSize.max,
    children: gap > 0
        ? buildChildrenWithGap(json['children'], gap, horizontal: false)
        : buildChildren(json['children']),
  );
}

/// ============================
/// Charts & Graphics
/// ============================

Widget buildProgressRing(Map<String, dynamic> json) {
  return ProgressRing(value: (json['value'] ?? 0.0).toDouble());
}

class ProgressRing extends StatelessWidget {
  final double value;

  const ProgressRing({super.key, required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: CustomPaint(painter: _RingPainter(value)),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double value;

  _RingPainter(this.value);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 4.0;
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;

    final bg =
        Paint()
          ..color = Colors.grey.withValues(alpha: 0.2)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke;

    final fg =
        Paint()
          ..color = const Color(0xFF5B6CFF)
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke;

    canvas.drawCircle(center, radius, bg);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -1.57,
      6.28 * value.clamp(0.0, 1.0),
      false,
      fg,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

/// ============================
/// Utils
/// ============================

Color? _color(dynamic value) {
  if (value is int) return Color(value);
  if (value is String && value.startsWith('#')) {
    return Color(int.parse(value.replaceFirst('#', '0xff')));
  }
  return null;
}

CrossAxisAlignment? _alignment(String? value) {
  switch (value) {
    case 'center':
      return CrossAxisAlignment.center;
    case 'end':
      return CrossAxisAlignment.end;
    case 'stretch':
      return CrossAxisAlignment.stretch;
    case 'start':
      return CrossAxisAlignment.start;
  }
  return null;
}

MainAxisAlignment? _mainAlignment(String? value) {
  switch (value) {
    case 'center':
      return MainAxisAlignment.center;
    case 'spaceBetween':
      return MainAxisAlignment.spaceBetween;
    case 'end':
      return MainAxisAlignment.end;
  }
  return null;
}

TextAlign? _textAlign(String? value) {
  switch (value) {
    case 'center':
      return TextAlign.center;
    case 'right':
      return TextAlign.right;
  }
  return TextAlign.left;
}

FontWeight _fontWeight(dynamic value) {
  if (value is String) {
    switch (value.toLowerCase()) {
      case 'bold':
        return FontWeight.bold;
      case 'medium':
        return FontWeight.w500;
      case 'normal':
        return FontWeight.normal;
      case 'light':
        return FontWeight.w300;
      default:
        return FontWeight.normal;
    }
  }
  // Handle numeric values (100, 200, 300, 400, 500, 600, 700, 800, 900)
  final weight = (value as num).toInt();
  final index = (weight ~/ 100) - 1; // 100->0, 200->1, 600->5, etc.
  return FontWeight.values[index.clamp(0, 8)];
}

IconData _getIconData(String? name) {
  switch (name) {
    case 'arrowBack':
      return Icons.arrow_back_ios;
    case 'person':
      return Icons.person_outline;
    case 'personSimple':
      return Icons.person;
    case 'accountCircle':
      return Icons.account_circle_outlined;
    case 'menu':
      return Icons.menu;
    case 'close':
      return Icons.close;
    case 'search':
      return Icons.search;
    case 'cart':
      return Icons.shopping_cart_outlined;
    case 'heart':
      return Icons.favorite_border;
    case 'star':
      return Icons.star_border;
    case 'home':
      return Icons.home_outlined;
    case 'settings':
      return Icons.settings_outlined;
    default:
      return Icons.circle;
  }
}

EdgeInsets? _edgeInsets(dynamic value) {
  if (value == null) return null;
  if (value is num) return EdgeInsets.all(value.toDouble());
  if (value is Map) {
    return EdgeInsets.only(
      top: (value['top'] as num?)?.toDouble() ?? 0,
      bottom: (value['bottom'] as num?)?.toDouble() ?? 0,
      left: (value['left'] as num?)?.toDouble() ?? 0,
      right: (value['right'] as num?)?.toDouble() ?? 0,
    );
  }
  return null;
}

BorderRadius? _borderRadius(dynamic value) {
  if (value == null) return null;
  if (value is num) return BorderRadius.circular(value.toDouble());
  return null;
}

Widget _error(String message) {
  return Container(
    padding: const EdgeInsets.all(12),
    color: Colors.red.withValues(alpha: 0.1),
    child: Text(message, style: const TextStyle(color: Colors.red)),
  );
}
