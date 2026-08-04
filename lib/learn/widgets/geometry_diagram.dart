import 'package:flutter/material.dart';

class GeometryDiagram extends StatelessWidget {
  const GeometryDiagram({
    super.key,
    required this.type,
    this.labels,
  });

  final String type;
  final Map<String, dynamic>? labels;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 100,
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFE6E0D5),
        ),
      ),
      child: CustomPaint(
        painter: _GeometryPainter(
          type,
          labels,
        ),
      ),
    );
  }
}

class _GeometryPainter extends CustomPainter {
  _GeometryPainter(this.type, this.labels);

  final String type;
  final Map<String, dynamic>? labels;

  static const Color lineColor = Color(0xFF245E68);
  static const Color accentColor = Color(0xFFFF8C42);
  static const Color fillColor = Color(0xFFEAF5F4);
  static const Color labelColor = Color(0xFF171717);

  @override
  void paint(Canvas canvas, Size size) {
    switch (type) {
      case 'trapezoid':
      case 'trapezoid_median':
      case 'isosceles_trapezoid':
        _drawTrapezoid(canvas, size);
        break;

      case 'kite':
      case 'kite_diagonals':
        _drawKite(canvas, size);
        break;

      case 'triangle_sss':
      case 'triangle_sas':
      case 'triangle_asa':
      case 'triangle_aas':
      case 'triangle_hl':
      case 'triangle_cpctc':
      case 'triangle_proof':
      case 'isosceles_triangle':
      case 'triangle_midline':
        _drawTriangles(canvas, size);
        break;

      case 'perpendicular_bisector':
        _drawPerpendicularBisector(canvas, size);
        break;

      default:
        _drawFallback(canvas, size);
    }
  }

  Paint _linePaint({
    double width = 3,
    Color color = lineColor,
  }) {
    return Paint()
      ..color = color
      ..strokeWidth = width
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
  }

  Paint _fillPaint() {
    return Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill;
  }

  void _drawText(
    Canvas canvas,
    String text,
    Offset position, {
    double fontSize = 10,
    FontWeight fontWeight = FontWeight.w700,
    Color color = labelColor,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    painter.paint(
      canvas,
      Offset(
        position.dx - painter.width / 2,
        position.dy - painter.height / 2,
      ),
    );
  }

  void _drawTrapezoid(Canvas canvas, Size size) {
    final topLeft = Offset(size.width * 0.34, size.height * 0.24);
    final topRight = Offset(size.width * 0.66, size.height * 0.24);
    final bottomLeft = Offset(size.width * 0.18, size.height * 0.78);
    final bottomRight = Offset(size.width * 0.82, size.height * 0.78);

    final path = Path()
      ..moveTo(topLeft.dx, topLeft.dy)
      ..lineTo(topRight.dx, topRight.dy)
      ..lineTo(bottomRight.dx, bottomRight.dy)
      ..lineTo(bottomLeft.dx, bottomLeft.dy)
      ..close();

    canvas.drawPath(path, _fillPaint());
    canvas.drawPath(path, _linePaint());

    _drawText(canvas, 'A', bottomLeft + const Offset(-12, 12));
    _drawText(canvas, 'B', bottomRight + const Offset(12, 12));
    _drawText(canvas, 'C', topRight + const Offset(10, -14));
    _drawText(canvas, 'D', topLeft + const Offset(-10, -14));

    _drawParallelMarks(
      canvas,
      topLeft,
      topRight,
    );

    _drawParallelMarks(
      canvas,
      bottomLeft,
      bottomRight,
    );

    if (type == 'isosceles_trapezoid') {
      _drawTickMark(canvas, topLeft, bottomLeft);
      _drawTickMark(canvas, topRight, bottomRight);
    }

    if (type == 'trapezoid_median') {
      final midLeft = Offset.lerp(topLeft, bottomLeft, 0.5)!;
      final midRight = Offset.lerp(topRight, bottomRight, 0.5)!;

      canvas.drawLine(
        midLeft,
        midRight,
        _linePaint(
          width: 2.5,
          color: accentColor,
        ),
      );

      _drawText(
        canvas,
        'median',
        Offset(
          size.width / 2,
          midLeft.dy - 16,
        ),
        fontSize: 13,
        color: accentColor,
      );
    }
  }

  void _drawKite(Canvas canvas, Size size) {
    final top = Offset(size.width * 0.5, size.height * 0.12);
    final left = Offset(size.width * 0.22, size.height * 0.48);
    final right = Offset(size.width * 0.78, size.height * 0.48);
    final bottom = Offset(size.width * 0.5, size.height * 0.88);

    final path = Path()
      ..moveTo(top.dx, top.dy)
      ..lineTo(right.dx, right.dy)
      ..lineTo(bottom.dx, bottom.dy)
      ..lineTo(left.dx, left.dy)
      ..close();

    canvas.drawPath(path, _fillPaint());
    canvas.drawPath(path, _linePaint());

    _drawText(canvas, 'T', top + const Offset(0, -14));
    _drawText(canvas, 'L', left + const Offset(-14, 0));
    _drawText(canvas, 'R', right + const Offset(14, 0));
    _drawText(canvas, 'B', bottom + const Offset(0, 16));

    _drawTickMark(canvas, top, left);
    _drawTickMark(canvas, top, right);

    _drawDoubleTickMark(canvas, left, bottom);
    _drawDoubleTickMark(canvas, right, bottom);

    if (type == 'kite_diagonals') {
      canvas.drawLine(
        top,
        bottom,
        _linePaint(
          width: 2,
          color: accentColor,
        ),
      );

      canvas.drawLine(
        left,
        right,
        _linePaint(
          width: 2,
          color: accentColor,
        ),
      );

      final center = Offset(size.width * 0.5, size.height * 0.48);

      final marker = Path()
        ..moveTo(center.dx, center.dy)
        ..lineTo(center.dx + 13, center.dy)
        ..lineTo(center.dx + 13, center.dy + 13)
        ..lineTo(center.dx, center.dy + 13);

      canvas.drawPath(
        marker,
        _linePaint(
          width: 2,
          color: accentColor,
        ),
      );
    }
  }

  void _drawTriangles(Canvas canvas, Size size) {
    final leftTriangle = <Offset>[
      Offset(size.width * 0.12, size.height * 0.78),
      Offset(size.width * 0.37, size.height * 0.22),
      Offset(size.width * 0.48, size.height * 0.78),
    ];

    final rightTriangle = <Offset>[
      Offset(size.width * 0.56, size.height * 0.78),
      Offset(size.width * 0.76, size.height * 0.22),
      Offset(size.width * 0.90, size.height * 0.78),
    ];

    // Draw the triangles first
    _drawTrianglePath(canvas, leftTriangle);
    _drawTrianglePath(canvas, rightTriangle);

    // Dynamic labels from backend
    final firstLabels =
        (labels?['first'] as List?)?.map((e) => e.toString()).toList() ??
            ['A', 'B', 'C'];

    final secondLabels =
        (labels?['second'] as List?)?.map((e) => e.toString()).toList() ??
            ['D', 'E', 'F'];

    // Left triangle labels
    _drawText(
      canvas,
      firstLabels[0],
      leftTriangle[0] + const Offset(-10, 12),
    );

    _drawText(
      canvas,
      firstLabels[1],
      leftTriangle[1] + const Offset(0, -14),
    );

    _drawText(
      canvas,
      firstLabels[2],
      leftTriangle[2] + const Offset(10, 12),
    );

    // Right triangle labels
    _drawText(
      canvas,
      secondLabels[0],
      rightTriangle[0] + const Offset(-10, 12),
    );

    _drawText(
      canvas,
      secondLabels[1],
      rightTriangle[1] + const Offset(0, -14),
    );

    _drawText(
      canvas,
      secondLabels[2],
      rightTriangle[2] + const Offset(10, 12),
    );

    // ===== SSS =====
    if (type == 'triangle_sss') {
      _drawTickMark(canvas, leftTriangle[0], leftTriangle[1]);
      _drawTickMark(canvas, rightTriangle[0], rightTriangle[1]);

      _drawDoubleTickMark(canvas, leftTriangle[1], leftTriangle[2]);
      _drawDoubleTickMark(canvas, rightTriangle[1], rightTriangle[2]);

      _drawTripleTickMark(canvas, leftTriangle[0], leftTriangle[2]);
      _drawTripleTickMark(canvas, rightTriangle[0], rightTriangle[2]);
    }

    // ===== SAS =====
    if (type == 'triangle_sas') {
      _drawTickMark(canvas, leftTriangle[0], leftTriangle[1]);
      _drawTickMark(canvas, rightTriangle[0], rightTriangle[1]);

      _drawDoubleTickMark(canvas, leftTriangle[0], leftTriangle[2]);
      _drawDoubleTickMark(canvas, rightTriangle[0], rightTriangle[2]);

      _drawAngleArc(canvas, leftTriangle[0], accentColor);
      _drawAngleArc(canvas, rightTriangle[0], accentColor);
    }

    // ===== ASA / AAS =====
    if (type == 'triangle_asa' || type == 'triangle_aas') {
      _drawAngleArc(canvas, leftTriangle[0], accentColor);
      _drawAngleArc(canvas, rightTriangle[0], accentColor);

      _drawAngleArc(
        canvas,
        leftTriangle[2],
        const Color(0xFF8B5CF6),
      );

      _drawAngleArc(
        canvas,
        rightTriangle[2],
        const Color(0xFF8B5CF6),
      );

      _drawTickMark(canvas, leftTriangle[0], leftTriangle[2]);
      _drawTickMark(canvas, rightTriangle[0], rightTriangle[2]);
    }

    // ===== HL =====
    if (type == 'triangle_hl') {
      _drawRightAngle(canvas, leftTriangle[0]);
      _drawRightAngle(canvas, rightTriangle[0]);

      _drawTickMark(canvas, leftTriangle[1], leftTriangle[2]);
      _drawTickMark(canvas, rightTriangle[1], rightTriangle[2]);

      _drawDoubleTickMark(canvas, leftTriangle[0], leftTriangle[1]);
      _drawDoubleTickMark(canvas, rightTriangle[0], rightTriangle[1]);
    }

    // ===== CPCTC =====
    if (type == 'triangle_cpctc') {
      _drawTickMark(canvas, leftTriangle[0], leftTriangle[1]);
      _drawTickMark(canvas, rightTriangle[0], rightTriangle[1]);

      _drawAngleArc(canvas, leftTriangle[2], accentColor);
      _drawAngleArc(canvas, rightTriangle[2], accentColor);

      _drawText(
        canvas,
        "CPCTC",
        Offset(size.width * 0.5, size.height * 0.10),
        color: accentColor,
      );
    }

    // ===== Isosceles Triangle =====
    if (type == 'isosceles_triangle') {
      _drawTickMark(canvas, leftTriangle[0], leftTriangle[1]);
      _drawTickMark(canvas, leftTriangle[1], leftTriangle[2]);
    }

    // ===== Midline =====
    if (type == 'triangle_midline') {
      final leftMid = Offset.lerp(
        leftTriangle[0],
        leftTriangle[1],
        0.5,
      )!;

      final rightMid = Offset.lerp(
        leftTriangle[1],
        leftTriangle[2],
        0.5,
      )!;

      canvas.drawLine(
        leftMid,
        rightMid,
        _linePaint(
          width: 2.5,
          color: accentColor,
        ),
      );
    }
  }

  void _drawPerpendicularBisector(
    Canvas canvas,
    Size size,
  ) {
    final left = Offset(size.width * 0.18, size.height * 0.72);
    final right = Offset(size.width * 0.82, size.height * 0.72);
    final midpoint = Offset(size.width * 0.5, size.height * 0.72);
    final top = Offset(size.width * 0.5, size.height * 0.18);

    canvas.drawLine(left, right, _linePaint());
    canvas.drawLine(
      midpoint,
      top,
      _linePaint(
        width: 2.5,
        color: accentColor,
      ),
    );

    canvas.drawLine(top, left, _linePaint());
    canvas.drawLine(top, right, _linePaint());

    _drawText(canvas, 'A', left + const Offset(-12, 14));
    _drawText(canvas, 'B', right + const Offset(12, 14));
    _drawText(canvas, 'M', midpoint + const Offset(0, 16));
    _drawText(canvas, 'P', top + const Offset(0, -14));

    _drawTickMark(canvas, top, left);
    _drawTickMark(canvas, top, right);

    _drawRightAngle(canvas, midpoint);
  }

  void _drawTrianglePath(
    Canvas canvas,
    List<Offset> points,
  ) {
    final path = Path()
      ..moveTo(points[0].dx, points[0].dy)
      ..lineTo(points[1].dx, points[1].dy)
      ..lineTo(points[2].dx, points[2].dy)
      ..close();

    canvas.drawPath(path, _fillPaint());
    canvas.drawPath(path, _linePaint());
  }

  void _drawParallelMarks(
    Canvas canvas,
    Offset start,
    Offset end,
  ) {
    final midpoint = Offset.lerp(start, end, 0.5)!;

    canvas.drawLine(
      midpoint + const Offset(-8, -6),
      midpoint,
      _linePaint(
        width: 2,
        color: accentColor,
      ),
    );

    canvas.drawLine(
      midpoint,
      midpoint + const Offset(-8, 6),
      _linePaint(
        width: 2,
        color: accentColor,
      ),
    );
  }

  void _drawTickMark(
    Canvas canvas,
    Offset start,
    Offset end,
  ) {
    _drawTicks(canvas, start, end, 1);
  }

  void _drawDoubleTickMark(
    Canvas canvas,
    Offset start,
    Offset end,
  ) {
    _drawTicks(canvas, start, end, 2);
  }

  void _drawTripleTickMark(
    Canvas canvas,
    Offset start,
    Offset end,
  ) {
    _drawTicks(canvas, start, end, 3);
  }

  void _drawTicks(
    Canvas canvas,
    Offset start,
    Offset end,
    int count,
  ) {
    final midpoint = Offset.lerp(start, end, 0.5)!;
    final direction = end - start;
    final length = direction.distance;

    if (length == 0) return;

    final normal = Offset(
      -direction.dy / length,
      direction.dx / length,
    );

    final tangent = Offset(
      direction.dx / length,
      direction.dy / length,
    );

    for (int index = 0; index < count; index++) {
      final shift = (index - (count - 1) / 2) * 7;

      final center = midpoint + tangent * shift;

      canvas.drawLine(
        center - normal * 7,
        center + normal * 7,
        _linePaint(
          width: 2,
          color: accentColor,
        ),
      );
    }
  }

  void _drawAngleArc(
    Canvas canvas,
    Offset vertex,
    Color color,
  ) {
    canvas.drawArc(
      Rect.fromCircle(
        center: vertex,
        radius: 18,
      ),
      -1.2,
      0.9,
      false,
      _linePaint(
        width: 2,
        color: color,
      ),
    );
  }

  void _drawRightAngle(
    Canvas canvas,
    Offset vertex,
  ) {
    final marker = Path()
      ..moveTo(vertex.dx + 4, vertex.dy - 4)
      ..lineTo(vertex.dx + 18, vertex.dy - 4)
      ..lineTo(vertex.dx + 18, vertex.dy - 18)
      ..lineTo(vertex.dx + 4, vertex.dy - 18);

    canvas.drawPath(
      marker,
      _linePaint(
        width: 2,
        color: accentColor,
      ),
    );
  }

  void _drawFallback(Canvas canvas, Size size) {
    _drawText(
      canvas,
      'Geometry Diagram',
      Offset(
        size.width / 2,
        size.height / 2,
      ),
      color: lineColor,
    );
  }

  @override
  bool shouldRepaint(
    covariant _GeometryPainter oldDelegate,
  ) {
    return oldDelegate.type != type;
  }
}
