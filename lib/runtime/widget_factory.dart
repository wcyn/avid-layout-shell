import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// ----------------------------
/// Types
/// ----------------------------

typedef WidgetBuilderFn = Widget Function(Map<String, dynamic> json);

/// ----------------------------
/// Public API
/// ----------------------------

Widget buildWidget(Map<String, dynamic>? json) {
  if (json == null) return const SizedBox.shrink();

  final type = json['type'];
  final builder = widgetRegistry[type];

  if (builder == null) {
    return _unsupported(type);
  }

  return builder(json);
}

List<Widget> buildChildren(dynamic children) {
  if (children == null || children is! List) return const [];
  return children.whereType<Map<String, dynamic>>().map(buildWidget).toList();
}

/// ----------------------------
/// Widget Registry
/// ----------------------------

final Map<String, WidgetBuilderFn> widgetRegistry = {
  // -------- Layout --------
  "Column": (json) {
    return Column(
      crossAxisAlignment: _crossAxis(json["crossAxisAlignment"]),
      mainAxisAlignment: _mainAxis(json["mainAxisAlignment"]),
      children: _withSpacing(
        buildChildren(json["children"]),
        json["spacing"],
        isRow: false,
      ),
    );
  },

  "Row": (json) {
    return Row(
      crossAxisAlignment: _crossAxis(json["crossAxisAlignment"]),
      mainAxisAlignment: _mainAxis(json["mainAxisAlignment"]),
      children: _withSpacing(
        buildChildren(json["children"]),
        json["spacing"],
        isRow: true,
      ),
    );
  },

  "Stack": (json) {
    return Stack(
      alignment: _alignment(json["alignment"]),
      children: buildChildren(json["children"]),
    );
  },

  "Padding": (json) {
    return Padding(
      padding: _edgeInsets(json["padding"]),
      child: buildWidget(json["child"]),
    );
  },

  "Center": (json) {
    return Center(child: buildWidget(json["child"]));
  },

  "SizedBox": (json) {
    return SizedBox(
      width: _toDouble(json["width"]),
      height: _toDouble(json["height"]),
      child: buildWidget(json["child"]),
    );
  },

  "Expanded": (json) {
    return Expanded(flex: json["flex"] ?? 1, child: buildWidget(json["child"]));
  },

  "Spacer": (json) {
    return Spacer(flex: json["flex"] ?? 1);
  },

  // -------- Surfaces --------
  "Container": (json) {
    return Container(
      padding: _edgeInsets(json["padding"]),
      margin: _edgeInsets(json["margin"]),
      width: _toDouble(json["width"]),
      height: _toDouble(json["height"]),
      decoration: BoxDecoration(
        color: _color(json["background"]),
        borderRadius: _radius(json["radius"]),
        border:
            json["borderColor"] != null
                ? Border.all(color: _color(json["borderColor"])!)
                : null,
        boxShadow: json["shadow"] == true ? _softShadow() : null,
        gradient: _gradient(json["gradient"]),
      ),
      child: buildWidget(json["child"]),
    );
  },

  "Card": (json) {
    return Container(
      padding: _edgeInsets(json["padding"]) ?? const EdgeInsets.all(16),
      margin: _edgeInsets(json["margin"]),
      decoration: BoxDecoration(
        color: _color(json["background"]) ?? Colors.white,
        borderRadius: _radius(json["radius"]) ?? BorderRadius.circular(20),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: buildChildren(json["children"]),
      ),
    );
  },

  // -------- Content --------
  "Text": (json) {
    return Text(
      json["value"] ?? "",
      textAlign: _textAlign(json["align"]),
      style: TextStyle(
        fontSize: _toDouble(json["fontSize"]) ?? 16,
        fontWeight: _fontWeight(json["fontWeight"]),
        color: _color(json["color"]),
        height: _toDouble(json["lineHeight"]),
      ),
    );
  },

  "Image": (json) {
    return Image.network(
      json["src"],
      width: _toDouble(json["width"]),
      height: _toDouble(json["height"]),
      fit: _boxFit(json["fit"]),
    );
  },

  "Icon": (json) {
    return Icon(
      _icon(json["name"]),
      size: _toDouble(json["size"]),
      color: _color(json["color"]),
    );
  },

  "Avatar": (json) {
    final size = _toDouble(json["size"]) ?? 40;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: _color(json["background"]) ?? Colors.grey.shade300,
        shape: BoxShape.circle,
      ),
      child: Center(
        child: Icon(_icon(json["icon"]), size: size * 0.5, color: Colors.white),
      ),
    );
  },

  // -------- Interaction --------
  "Button": (json) {
    return ElevatedButton(
      onPressed: () {
        // action wiring later
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: _color(json["background"]),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: const StadiumBorder(),
        elevation: 0,
      ),
      child: Text(json["label"] ?? ""),
    );
  },

  "IconButton": (json) {
    return IconButton(icon: Icon(_icon(json["icon"])), onPressed: () {});
  },

  // -------- App Structure --------
  "Scaffold": (json) {
    return Scaffold(
      backgroundColor: _color(json["background"]),
      appBar:
          json["appBar"] != null
              ? AppBar(
                title: buildWidget(json["appBar"]["title"]),
                backgroundColor: _color(json["appBar"]["background"]),
                elevation: 0,
              )
              : null,
      body: buildWidget(json["body"]),
    );
  },

  // -------- V2 Widgets: Glass & Modern --------
  "GlassCard": (json) {
    return ClipRRect(
      borderRadius: _radius(json["radius"]) ?? BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(
          sigmaX: _toDouble(json["blur"]) ?? 16,
          sigmaY: _toDouble(json["blur"]) ?? 16,
        ),
        child: Container(
          padding: _edgeInsets(json["padding"]) ?? const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: _gradient(json["gradient"]) ??
                LinearGradient(
                  colors: [
                    Colors.white.withValues(alpha: _toDouble(json["opacity"]) ?? 0.6),
                    Colors.white.withValues(alpha: (_toDouble(json["opacity"]) ?? 0.6) * 0.8),
                  ],
                ),
            borderRadius: _radius(json["radius"]) ?? BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.2),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: buildChildren(json["children"]),
          ),
        ),
      ),
    );
  },

  "ProgressRing": (json) {
    final value = _toDouble(json["value"]) ?? 0.0;
    final size = _toDouble(json["size"]) ?? 120;
    final thickness = _toDouble(json["thickness"]) ?? 10;
    final bgColor = _color(json["backgroundColor"]) ?? const Color(0xFFE5E7EB);
    final fgColor = _color(json["foregroundColor"]) ?? const Color(0xFF2ED3A6);
    final label = json["label"];

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _ProgressRingPainter(
              value: value.clamp(0.0, 1.0),
              backgroundColor: bgColor,
              foregroundColor: fgColor,
              thickness: thickness,
            ),
          ),
          if (label != null)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "${(value * 100).toInt()}%",
                  style: TextStyle(
                    fontSize: size * 0.15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: size * 0.08,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  },

  "StatCard": (json) {
    final trendDirection = json["trendDirection"];
    final accentColor = _color(json["accentColor"]) ?? const Color(0xFF2ED3A6);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: _softShadow(),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (json["icon"] != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_icon(json["icon"]), color: accentColor, size: 20),
                ),
              const Spacer(),
              if (json["trend"] != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: trendDirection == "up"
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        trendDirection == "up"
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                        size: 12,
                        color: trendDirection == "up" ? Colors.green : Colors.red,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        json["trend"],
                        style: TextStyle(
                          color: trendDirection == "up" ? Colors.green : Colors.red,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            json["title"] ?? "",
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            json["value"] ?? "",
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  },

  "LineChart": (json) {
    final values = (json["values"] as List?)?.map((v) => (v as num).toDouble()).toList() ?? [];
    final height = _toDouble(json["height"]) ?? 160;
    final strokeColor = _color(json["strokeColor"]) ?? const Color(0xFF2ED3A6);
    final fillGradient = json["fillGradient"];
    final smooth = json["smooth"] ?? true;

    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _LineChartPainter(
          values: values,
          strokeColor: strokeColor,
          fillColors: fillGradient != null
              ? (fillGradient as List).map((c) => _color(c)).whereType<Color>().toList()
              : [strokeColor.withValues(alpha: 0.2), strokeColor.withValues(alpha: 0.0)],
          smooth: smooth,
        ),
        child: Container(),
      ),
    );
  },

  "BarChart": (json) {
    final values = (json["values"] as List?)?.map((v) => (v as num).toDouble()).toList() ?? [];
    final height = _toDouble(json["height"]) ?? 140;
    final barColor = _color(json["barColor"]) ?? const Color(0xFF6366F1);
    final cornerRadius = _toDouble(json["cornerRadius"]) ?? 6;

    return SizedBox(
      height: height,
      child: CustomPaint(
        painter: _BarChartPainter(
          values: values,
          barColor: barColor,
          cornerRadius: cornerRadius,
        ),
        child: Container(),
      ),
    );
  },

  "SegmentedProgress": (json) {
    final segments = json["segments"] ?? 5;
    final current = json["current"] ?? 0;
    final activeColor = _color(json["activeColor"]) ?? const Color(0xFF2ED3A6);
    final inactiveColor = _color(json["inactiveColor"]) ?? const Color(0xFFE5E7EB);

    return Row(
      children: List.generate(segments, (index) {
        return Expanded(
          child: Container(
            height: 4,
            margin: EdgeInsets.only(right: index < segments - 1 ? 8 : 0),
            decoration: BoxDecoration(
              color: index < current ? activeColor : inactiveColor,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  },
};

/// ----------------------------
/// Helpers
/// ----------------------------

Widget _unsupported(String? type) {
  return Container(
    padding: const EdgeInsets.all(12),
    color: Colors.red.shade100,
    child: Text("Unsupported widget: $type"),
  );
}

List<Widget> _withSpacing(
  List<Widget> children,
  dynamic spacing, {
  required bool isRow,
}) {
  final gap = _toDouble(spacing) ?? 0;
  if (gap == 0 || children.isEmpty) return children;

  final spaced = <Widget>[];
  for (var i = 0; i < children.length; i++) {
    spaced.add(children[i]);
    if (i < children.length - 1) {
      spaced.add(SizedBox(width: isRow ? gap : 0, height: isRow ? 0 : gap));
    }
  }
  return spaced;
}

EdgeInsets _edgeInsets(dynamic value) {
  if (value == null) return EdgeInsets.zero;
  if (value is num) return EdgeInsets.all(value.toDouble());
  if (value is List && value.length == 4) {
    return EdgeInsets.fromLTRB(
      value[0].toDouble(),
      value[1].toDouble(),
      value[2].toDouble(),
      value[3].toDouble(),
    );
  }
  return EdgeInsets.zero;
}

BorderRadius? _radius(dynamic value) {
  if (value is num) {
    return BorderRadius.circular(value.toDouble());
  }
  return null;
}

Color? _color(dynamic value) {
  if (value == null) return null;
  if (value is int) return Color(value);
  if (value is String && value.startsWith("#")) {
    return Color(int.parse(value.substring(1), radix: 16) + 0xFF000000);
  }
  return null;
}

double? _toDouble(dynamic v) {
  if (v is num) return v.toDouble();
  return null;
}

List<BoxShadow> _softShadow() {
  return [
    BoxShadow(
      color: Colors.black.withValues(alpha: 0.08),
      blurRadius: 24,
      offset: const Offset(0, 12),
    ),
  ];
}

FontWeight _fontWeight(dynamic value) {
  switch (value) {
    case "bold":
      return FontWeight.w600;
    case "medium":
      return FontWeight.w500;
    default:
      return FontWeight.normal;
  }
}

TextAlign _textAlign(dynamic value) {
  switch (value) {
    case "center":
      return TextAlign.center;
    case "right":
      return TextAlign.right;
    default:
      return TextAlign.left;
  }
}

MainAxisAlignment _mainAxis(dynamic value) {
  switch (value) {
    case "center":
      return MainAxisAlignment.center;
    case "spaceBetween":
      return MainAxisAlignment.spaceBetween;
    default:
      return MainAxisAlignment.start;
  }
}

CrossAxisAlignment _crossAxis(dynamic value) {
  switch (value) {
    case "center":
      return CrossAxisAlignment.center;
    default:
      return CrossAxisAlignment.start;
  }
}

Alignment _alignment(dynamic value) {
  if (value == "center") return Alignment.center;
  return Alignment.topLeft;
}

BoxFit _boxFit(dynamic value) {
  switch (value) {
    case "cover":
      return BoxFit.cover;
    case "contain":
      return BoxFit.contain;
    default:
      return BoxFit.fill;
  }
}

Gradient? _gradient(dynamic value) {
  if (value is! List || value.length < 2) return null;
  return LinearGradient(
    colors: value.map((c) => _color(c)).whereType<Color>().toList(),
  );
}

IconData _icon(String? name) {
  switch (name) {
    case "heart":
      return Icons.favorite;
    case "search":
      return Icons.search;
    case "user":
      return Icons.person;
    case "settings":
      return Icons.settings;
    default:
      return Icons.circle;
  }
}

/// ----------------------------
/// Custom Painters (V2)
/// ----------------------------

class _ProgressRingPainter extends CustomPainter {
  final double value;
  final Color backgroundColor;
  final Color foregroundColor;
  final double thickness;

  _ProgressRingPainter({
    required this.value,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - thickness) / 2;

    // Background circle
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Foreground arc
    final fgPaint = Paint()
      ..color = foregroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * value;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_ProgressRingPainter oldDelegate) =>
      value != oldDelegate.value ||
      backgroundColor != oldDelegate.backgroundColor ||
      foregroundColor != oldDelegate.foregroundColor;
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final Color strokeColor;
  final List<Color> fillColors;
  final bool smooth;

  _LineChartPainter({
    required this.values,
    required this.strokeColor,
    required this.fillColors,
    required this.smooth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final max = values.reduce(math.max);
    final min = values.reduce(math.min);
    final range = max - min;
    if (range == 0) return;

    final stepX = size.width / (values.length - 1);

    // Build path
    final path = Path();
    final fillPath = Path();

    for (var i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - ((values[i] - min) / range) * size.height;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        if (smooth && i > 0) {
          final prevX = (i - 1) * stepX;
          final prevY = size.height - ((values[i - 1] - min) / range) * size.height;
          final cpX = (prevX + x) / 2;

          path.cubicTo(cpX, prevY, cpX, y, x, y);
          fillPath.cubicTo(cpX, prevY, cpX, y, x, y);
        } else {
          path.lineTo(x, y);
          fillPath.lineTo(x, y);
        }
      }
    }

    // Fill gradient
    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: fillColors,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawPath(fillPath, fillPaint);

    // Stroke
    final strokePaint = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(path, strokePaint);
  }

  @override
  bool shouldRepaint(_LineChartPainter oldDelegate) =>
      values != oldDelegate.values || strokeColor != oldDelegate.strokeColor;
}

class _BarChartPainter extends CustomPainter {
  final List<double> values;
  final Color barColor;
  final double cornerRadius;

  _BarChartPainter({
    required this.values,
    required this.barColor,
    required this.cornerRadius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;

    final max = values.reduce(math.max);
    if (max == 0) return;

    final barWidth = (size.width / values.length) * 0.6;
    final spacing = (size.width / values.length) * 0.4;

    for (var i = 0; i < values.length; i++) {
      final x = (i * (barWidth + spacing)) + spacing / 2;
      final barHeight = (values[i] / max) * size.height;
      final y = size.height - barHeight;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        Radius.circular(cornerRadius),
      );

      final paint = Paint()
        ..color = barColor
        ..style = PaintingStyle.fill;

      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(_BarChartPainter oldDelegate) =>
      values != oldDelegate.values || barColor != oldDelegate.barColor;
}
