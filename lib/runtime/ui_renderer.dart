import 'package:flutter/material.dart';
import 'widget_factory.dart';

class UIRenderer extends StatelessWidget {
  final Map<String, dynamic> spec;

  const UIRenderer({super.key, required this.spec});

  @override
  Widget build(BuildContext context) {
    return buildWidget(spec);
  }
}
