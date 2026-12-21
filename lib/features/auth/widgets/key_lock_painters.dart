import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Shared geometry helper mapping OTP digits ('0'–'9') to realistic pin/notch
/// depths matching a 6-pin brass key & tumbler lock.
double otpDigitNotchDepth(String? digit) {
  if (digit == null || digit.isEmpty) return 0.0;
  final d = int.tryParse(digit);
  if (d == null) return 0.0;
  // Distinct non-monotonic distribution so adjacent digits look visibly carved.
  const depths = [0.42, 0.56, 0.72, 0.48, 0.68, 0.85, 0.52, 0.82, 0.62, 0.90];
  return depths[d.clamp(0, 9)];
}

/// Draws the brushed brass horizontal key with animated V-notches for each of
/// the 6 OTP slots, vertical guide beam flashes, and cutting sparks.
class GoldenKeyPainter extends CustomPainter {
  final List<double> notchProgress;
  final int? activeCutIndex;
  final double beamStrength;
  final bool isError;
  final bool reduceEffects;
  final List<double> slotCentersRatio;

  GoldenKeyPainter({
    required this.notchProgress,
    required this.activeCutIndex,
    required this.beamStrength,
    this.isError = false,
    this.reduceEffects = false,
    this.slotCentersRatio = const [0.10, 0.25, 0.40, 0.55, 0.70, 0.85],
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bladeLeft = 8.0;
    final bowCenterX = size.width - 28.0;
    final collarX = bowCenterX - 18.0;
    final bladeRight = collarX;
    final bladeTop = size.height * 0.42;
    final bladeBottom = size.height * 0.86;
    final bladeHeight = bladeBottom - bladeTop;
    final bladeRect = Rect.fromLTRB(
      bladeLeft,
      bladeTop,
      bladeRight,
      bladeBottom,
    );

    // Subtle soft ambient shadow under the golden key.
    final shadowPath = _buildBladePath(
      bladeRect: bladeRect.shift(const Offset(0, 4)),
      notchProgress: notchProgress,
      slotCentersRatio: slotCentersRatio,
    );
    final shadowPaint = Paint()..color = Colors.black.withValues(alpha: 0.16);
    if (!reduceEffects) {
      shadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    }
    canvas.drawPath(shadowPath, shadowPaint);

    // Carve top profile notches dynamically.
    final bladePath = _buildBladePath(
      bladeRect: bladeRect,
      notchProgress: notchProgress,
      slotCentersRatio: slotCentersRatio,
    );

    final bladeGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isError
          ? const [
              Color(0xFFF3D590),
              Color(0xFFDFB054),
              Color(0xFFB37C23),
              Color(0xFFE7BC64),
            ]
          : const [
              Color(0xFFF7E29C),
              Color(0xFFE2BA59),
              Color(0xFFB8882D),
              Color(0xFFECBF64),
            ],
      stops: const [0.0, 0.34, 0.74, 1.0],
    );

    canvas.drawPath(
      bladePath,
      Paint()..shader = bladeGradient.createShader(bladeRect),
    );

    // Recessed horizontal keyway groove along lower blade.
    final grooveRect = RRect.fromRectAndRadius(
      Rect.fromLTRB(
        bladeLeft + 10,
        bladeBottom - bladeHeight * 0.30,
        bladeRight - 6,
        bladeBottom - bladeHeight * 0.14,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(
      grooveRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7D5817), Color(0xFFD6A84A)],
        ).createShader(grooveRect.outerRect),
    );

    // Metallic bevel outline.
    canvas.drawPath(
      bladePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFF8C641B).withValues(alpha: 0.78),
    );

    // Ornate collar & clover bow on the right.
    _drawCollarAndBow(canvas, size, bladeTop, bladeBottom, collarX, bowCenterX);

    // Active laser beam & spark particles at the newly cut tooth.
    if (activeCutIndex != null &&
        activeCutIndex! >= 0 &&
        activeCutIndex! < slotCentersRatio.length &&
        beamStrength > 0.01) {
      final cutX =
          bladeLeft +
          (bladeRight - bladeLeft) * slotCentersRatio[activeCutIndex!];
      final cutDepth =
          notchProgress[activeCutIndex!].clamp(0.0, 1.0) * (bladeHeight * 0.42);
      final hitY = bladeTop + cutDepth * 0.65;

      // Vertical laser beam coming from digit box.
      final beamRect = Rect.fromLTWH(cutX - 4, 0, 8, hitY + 4);
      canvas.drawRect(
        beamRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF6366F1).withValues(alpha: 0.0),
              const Color(0xFF6366F1).withValues(alpha: 0.48 * beamStrength),
              const Color(0xFFFFD166).withValues(alpha: 0.85 * beamStrength),
            ],
          ).createShader(beamRect),
      );
      canvas.drawLine(
        Offset(cutX, 0),
        Offset(cutX, hitY),
        Paint()
          ..strokeWidth = 2.0
          ..color = const Color(0xFF818CF8)
              .withValues(alpha: 0.88 * beamStrength),
      );

      // Warm golden glow halo + radial sparks.
      final glowPaint = Paint()
        ..color = const Color(0xFFFF9F1C)
            .withValues(alpha: 0.45 * beamStrength);
      if (!reduceEffects) {
        glowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
      }
      canvas.drawCircle(
        Offset(cutX, hitY),
        (reduceEffects ? 9 : 14) * beamStrength,
        glowPaint,
      );
      canvas.drawCircle(
        Offset(cutX, hitY),
        4.2 * beamStrength,
        Paint()
          ..color = const Color(0xFFFFF3C4).withValues(alpha: beamStrength),
      );

      final sparkPaint = Paint()..strokeCap = StrokeCap.round;
      for (var i = 0; i < 8; i++) {
        final angle =
            -math.pi + (i / 7) * math.pi + (1.0 - beamStrength) * 0.35;
        final dist = 6.0 + (1.0 - beamStrength) * 18.0 + (i % 3) * 3.0;
        final sx = cutX + math.cos(angle) * dist;
        final sy = hitY + math.sin(angle) * dist;
        sparkPaint
          ..color =
              (i.isEven ? const Color(0xFFFFB703) : const Color(0xFFFB8500))
                  .withValues(alpha: beamStrength.clamp(0.0, 1.0))
          ..strokeWidth = 1.8;
        canvas.drawCircle(Offset(sx, sy), 1.6, sparkPaint);
      }
    }
  }

  Path _buildBladePath({
    required Rect bladeRect,
    required List<double> notchProgress,
    required List<double> slotCentersRatio,
  }) {
    final path = Path();
    final r = bladeRect.height * 0.34;
    final maxNotchDepth = bladeRect.height * 0.44;
    final halfNotchWidth = ((bladeRect.width) / 14.0).clamp(8.5, 13.5);

    path.moveTo(bladeRect.left, bladeRect.bottom - r);
    path.quadraticBezierTo(
      bladeRect.left,
      bladeRect.top,
      bladeRect.left + r,
      bladeRect.top,
    );

    var cursorX = bladeRect.left + r;
    for (var i = 0; i < slotCentersRatio.length; i++) {
      final centerX = bladeRect.left + bladeRect.width * slotCentersRatio[i];
      final progress = i < notchProgress.length
          ? notchProgress[i].clamp(0.0, 1.0)
          : 0.0;
      final leftEdge = (centerX - halfNotchWidth).clamp(
        cursorX,
        bladeRect.right - 4,
      );
      final rightEdge = (centerX + halfNotchWidth).clamp(
        leftEdge,
        bladeRect.right - 2,
      );
      final depth = maxNotchDepth * progress;

      path.lineTo(leftEdge, bladeRect.top);
      if (depth > 0.6) {
        final flatHalf = (halfNotchWidth * 0.28).clamp(2.5, 4.5);
        path.lineTo(centerX - flatHalf, bladeRect.top + depth);
        path.lineTo(centerX + flatHalf, bladeRect.top + depth);
      }
      path.lineTo(rightEdge, bladeRect.top);
      cursorX = rightEdge;
    }

    path.lineTo(bladeRect.right, bladeRect.top);
    path.lineTo(bladeRect.right, bladeRect.bottom);
    path.lineTo(bladeRect.left + r, bladeRect.bottom);
    path.quadraticBezierTo(
      bladeRect.left,
      bladeRect.bottom,
      bladeRect.left,
      bladeRect.bottom - r,
    );
    path.close();
    return path;
  }

  void _drawCollarAndBow(
    Canvas canvas,
    Size size,
    double bladeTop,
    double bladeBottom,
    double collarX,
    double bowCenterX,
  ) {
    final midY = (bladeTop + bladeBottom) / 2;
    final bladeH = bladeBottom - bladeTop;

    final collarRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(collarX + 3, midY),
        width: 8.5,
        height: bladeH + 10,
      ),
      const Radius.circular(3.5),
    );
    canvas.drawRRect(
      collarRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDF0B4), Color(0xFFD09C34), Color(0xFF91671B)],
        ).createShader(collarRect.outerRect),
    );
    canvas.drawRRect(
      collarRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = const Color(0xFF7D5615),
    );

    final bowFill = Paint()
      ..shader =
          const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFBE79D), Color(0xFFD8A53D), Color(0xFF9A6E1C)],
          ).createShader(
            Rect.fromCircle(center: Offset(bowCenterX + 4, midY), radius: 22),
          );
    final bowStroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = const Color(0xFF7D5615);

    // Three clover lobes matching the ornate golden bow in the reference clip.
    for (final offset in [
      Offset(bowCenterX + 3, midY - 12),
      Offset(bowCenterX + 12, midY),
      Offset(bowCenterX + 3, midY + 12),
    ]) {
      canvas.drawCircle(offset, 9.5, bowFill);
      canvas.drawCircle(offset, 9.5, bowStroke);
    }

    canvas.drawCircle(Offset(bowCenterX + 4, midY), 10.5, bowFill);
    canvas.drawCircle(Offset(bowCenterX + 4, midY), 10.5, bowStroke);
    canvas.drawCircle(
      Offset(bowCenterX + 4, midY),
      5.2,
      Paint()
        ..shader =
            const RadialGradient(
              colors: [Color(0xFFFFF4C2), Color(0xFFE09F3E), Color(0xFF8C5A12)],
            ).createShader(
              Rect.fromCircle(
                center: Offset(bowCenterX + 4, midY),
                radius: 5.5,
              ),
            ),
    );
  }

  @override
  bool shouldRepaint(covariant GoldenKeyPainter oldDelegate) {
    return true;
  }
}

/// Draws the cutaway brass padlock with 6 numbered spring-loaded tumblers,
/// shear line, testing scan glow, shackle pop-open state, and inserted key.
class CutawayPadlockPainter extends CustomPainter {
  final List<String> digits;
  final double testProgress; // 0..1 bounce testing pins
  final double unlockProgress; // 0..1 shackle opening & green alignment
  final bool isError;
  final bool isSuccess;
  final bool reduceEffects;

  CutawayPadlockPainter({
    required this.digits,
    required this.testProgress,
    required this.unlockProgress,
    this.isError = false,
    this.isSuccess = false,
    this.reduceEffects = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final keyAreaWidth = 34.0;
    final bodyW = size.width - keyAreaWidth - 16.0;
    final bodyLeft = 8.0;
    final bodyTop = size.height * 0.30;
    final bodyBottom = size.height - 10.0;
    final bodyRect = Rect.fromLTRB(
      bodyLeft,
      bodyTop,
      bodyLeft + bodyW,
      bodyBottom,
    );

    // 1. Golden arched shackle (lifts cleanly on success!).
    final shackleLift = unlockProgress * 12.0;
    final shackleStrokeW = 14.0;
    final shackleLeft = bodyLeft + bodyW * 0.22;
    final shackleRight = bodyLeft + bodyW * 0.78;
    final shackleTop = bodyTop - size.height * 0.24 - shackleLift;

    final shacklePath = Path()
      ..moveTo(shackleLeft, bodyTop + 4)
      ..lineTo(shackleLeft, shackleTop + 42)
      ..arcToPoint(
        Offset(shackleRight, shackleTop + 42),
        radius: Radius.circular((shackleRight - shackleLeft) / 2),
        clockwise: true,
      )
      ..lineTo(shackleRight, bodyTop + 4 - (shackleLift * 0.75));

    // Shackle shadow & metallic tube.
    final shackleShadowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = shackleStrokeW + 2
      ..strokeCap = StrokeCap.round
      ..color = Colors.black.withValues(alpha: 0.16);
    if (!reduceEffects) {
      shackleShadowPaint.maskFilter = const MaskFilter.blur(
        BlurStyle.normal,
        4,
      );
    }
    canvas.drawPath(shacklePath.shift(const Offset(0, 2)), shackleShadowPaint);
    canvas.drawPath(
      shacklePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = shackleStrokeW
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFF8C621B),
    );
    canvas.drawPath(
      shacklePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = shackleStrokeW - 3.2
        ..strokeCap = StrokeCap.round
        ..shader =
            const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFDF0B6), Color(0xFFDFB252), Color(0xFF9F7120)],
            ).createShader(
              Rect.fromLTRB(shackleLeft, shackleTop, shackleRight, bodyTop),
            ),
    );

    // 2. Padlock brass outer shell.
    final outerRRect = RRect.fromRectAndRadius(
      bodyRect,
      const Radius.circular(18),
    );
    final shellShadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.22);
    if (!reduceEffects) {
      shellShadowPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    }
    canvas.drawRRect(outerRRect.shift(const Offset(0, 6)), shellShadowPaint);
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFF2D47D),
            Color(0xFFD7A540),
            Color(0xFFB47E22),
            Color(0xFFD8A642),
          ],
        ).createShader(bodyRect),
    );
    canvas.drawRRect(
      outerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = const Color(0xFF7D5615),
    );

    // Rivet dots around perimeter.
    final rivetPaint = Paint()
      ..color = const Color(0xFF7D5615).withValues(alpha: 0.65);
    for (var x = bodyLeft + 14; x <= bodyRect.right - 14; x += 12) {
      canvas.drawCircle(Offset(x, bodyTop + 5.5), 1.2, rivetPaint);
      canvas.drawCircle(Offset(x, bodyBottom - 5.5), 1.2, rivetPaint);
    }

    // Engraved MyMoney nameplate at bottom rim.
    final engraved = TextPainter(
      text: const TextSpan(
        text: '•  MyMoney  •',
        style: TextStyle(
          color: Color(0xFF6B470D),
          fontSize: 8.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    engraved.paint(
      canvas,
      Offset(bodyRect.center.dx - engraved.width / 2, bodyBottom - 16),
    );

    // 3. Dark cutaway chamber interior.
    final chamberRect = Rect.fromLTRB(
      bodyLeft + 11,
      bodyTop + 11,
      bodyRect.right - 11,
      bodyBottom - 19,
    );
    final chamberRRect = RRect.fromRectAndRadius(
      chamberRect,
      const Radius.circular(11),
    );
    canvas.drawRRect(
      chamberRRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isSuccess
              ? const [Color(0xFF1A2F26), Color(0xFF233F32), Color(0xFF14241D)]
              : isError
              ? const [Color(0xFF331B1F), Color(0xFF422328), Color(0xFF281316)]
              : const [Color(0xFF202226), Color(0xFF32353B), Color(0xFF1C1E22)],
        ).createShader(chamberRect),
    );

    // Key blade sitting at bottom of chamber + key bow extending right.
    final keyBladeH = chamberRect.height * 0.25;
    final keyBladeTop = chamberRect.bottom - keyBladeH - 2;
    final keyBladeBottom = chamberRect.bottom - 2;
    final slotRatios = const [0.10, 0.25, 0.40, 0.55, 0.70, 0.85];
    final notchTargets = List<double>.generate(
      6,
      (i) => i < digits.length ? otpDigitNotchDepth(digits[i]) : 0.0,
    );

    final bladeRect = Rect.fromLTRB(
      chamberRect.left + 6,
      keyBladeTop,
      chamberRect.right + 16,
      keyBladeBottom,
    );
    final bladePainter = GoldenKeyPainter(
      notchProgress: notchTargets,
      activeCutIndex: null,
      beamStrength: 0,
      isError: isError,
      slotCentersRatio: slotRatios,
    );
    // Draw key blade & protruding bow cleanly aligned to the right side of the lock.
    final keyBladePath = bladePainter._buildBladePath(
      bladeRect: Rect.fromLTRB(
        chamberRect.left + 6,
        keyBladeTop,
        chamberRect.right + 12,
        keyBladeBottom,
      ),
      notchProgress: notchTargets,
      slotCentersRatio: slotRatios,
    );
    canvas.save();
    canvas.clipRRect(chamberRRect);
    canvas.drawPath(
      keyBladePath,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6DE96), Color(0xFFDFB451), Color(0xFFAD7D25)],
        ).createShader(bladeRect),
    );
    canvas.restore();

    // Right-hand protruding golden bow outside the brass body.
    bladePainter._drawCollarAndBow(
      canvas,
      size,
      keyBladeTop,
      keyBladeBottom,
      bodyRect.right + 2,
      bodyRect.right + 20,
    );

    // 4. Horizontal shear line across tumblers.
    final shearY = chamberRect.top + chamberRect.height * 0.54;
    final shearColor = isSuccess
        ? const Color(0xFF22C55E)
        : isError
        ? const Color(0xFFEF4444)
        : const Color(0xFFF43F5E).withValues(alpha: 0.72);
    canvas.drawLine(
      Offset(chamberRect.left + 4, shearY),
      Offset(chamberRect.right - 4, shearY),
      Paint()
        ..color = shearColor
        ..strokeWidth = isSuccess ? 2.2 : 1.4,
    );

    // 5. Six vertical tumblers, springs & digit indices.
    final usableLeft = chamberRect.left + 6;
    final usableWidth = (chamberRect.right + 12) - usableLeft;
    for (var i = 0; i < 6; i++) {
      final cx = usableLeft + usableWidth * slotRatios[i];
      if (cx > chamberRect.right - 10) continue;

      final digit = i < digits.length && digits[i].isNotEmpty ? digits[i] : '•';
      final tp = TextPainter(
        text: TextSpan(
          text: digit,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.90),
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, chamberRect.top + 4));

      // Testing bounce wave staggered cleanly across pins 0..5.
      final phase = ((testProgress * 1.45) - i * 0.08).clamp(0.0, 1.0);
      final bounce = math.sin(phase * math.pi * 2) * (1.0 - phase) * 5.0;
      final notchDepth = notchTargets[i] * (keyBladeH * 0.44);
      final pinBottomY = isSuccess
          ? keyBladeTop + notchDepth + 1.0
          : (keyBladeTop + notchDepth - 1.5 + bounce);
      final springTopY = chamberRect.top + 20.0;
      final pinTopY = (pinBottomY - 26.0).clamp(
        springTopY + 12.0,
        chamberRect.bottom - 18.0,
      );

      // Vertical laser test highlight while verifying.
      if (!isError && !isSuccess && phase > 0.05 && phase < 0.95) {
        canvas.drawLine(
          Offset(cx, chamberRect.top + 18),
          Offset(cx, keyBladeTop + 6),
          Paint()
            ..color = const Color(0xFF818CF8).withValues(alpha: 0.45)
            ..strokeWidth = 2.0,
        );
      }

      // Zig-zag metallic coil spring.
      final springPath = Path()..moveTo(cx, springTopY);
      const coils = 7;
      final springH = (pinTopY - springTopY).clamp(8.0, 42.0);
      for (var c = 0; c <= coils; c++) {
        final sy = springTopY + (springH / coils) * c;
        final sx = cx + (c.isEven ? -4.2 : 4.2);
        springPath.lineTo(sx, sy);
      }
      canvas.drawPath(
        springPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = const Color(0xFFD1D5DB),
      );

      // Upper driver pin & lower key pin (tapered tip resting into notch).
      final pinRect = Rect.fromLTRB(
        cx - 4.2,
        pinTopY,
        cx + 4.2,
        pinBottomY - 5,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(pinRect, const Radius.circular(2)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: isError
                ? const [
                    Color(0xFFFCA5A5),
                    Color(0xFFEF4444),
                    Color(0xFF991B1B),
                  ]
                : isSuccess
                ? const [
                    Color(0xFFD1FAE5),
                    Color(0xFF6EE7B7),
                    Color(0xFF10B981),
                  ]
                : const [
                    Color(0xFFE5E7EB),
                    Color(0xFF9CA3AF),
                    Color(0xFF4B5563),
                  ],
          ).createShader(pinRect),
      );
      // Tapered pin tip.
      final tip = Path()
        ..moveTo(cx - 4.2, pinBottomY - 5)
        ..lineTo(cx, pinBottomY)
        ..lineTo(cx + 4.2, pinBottomY - 5)
        ..close();
      canvas.drawPath(
        tip,
        Paint()
          ..color = isError
              ? const Color(0xFFDC2626)
              : isSuccess
              ? const Color(0xFF34D399)
              : const Color(0xFF9CA3AF),
      );

      // Small dark shear-split ring when aligned vs mismatched.
      canvas.drawRect(
        Rect.fromCenter(center: Offset(cx, shearY), width: 9.2, height: 2.4),
        Paint()
          ..color = isSuccess
              ? const Color(0xFF22C55E)
              : isError
              ? const Color(0xFFEF4444)
              : const Color(0xFF111827),
      );
    }

    // Subtle glass reflection diagonal sweep.
    canvas.save();
    canvas.clipRRect(chamberRRect);
    final glossPath = Path()
      ..moveTo(chamberRect.left - 10, chamberRect.bottom)
      ..lineTo(chamberRect.left + chamberRect.width * 0.45, chamberRect.top)
      ..lineTo(chamberRect.left + chamberRect.width * 0.72, chamberRect.top)
      ..lineTo(chamberRect.left + chamberRect.width * 0.27, chamberRect.bottom)
      ..close();
    canvas.drawPath(
      glossPath,
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CutawayPadlockPainter oldDelegate) => true;
}

/// 12-scallop glowing green "Verified" checkmark seal shown on OTP success.
class VerifiedSealPainter extends CustomPainter {
  final double progress;
  final bool reduceEffects;

  VerifiedSealPainter({required this.progress, this.reduceEffects = false});

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final p = progress.clamp(0.0, 1.0);
    final radius =
        (math.min(size.width, size.height) * 0.36) * (0.65 + 0.35 * p);

    // Subtle concentric emerald aura rings.
    canvas.drawCircle(
      center,
      radius * 1.42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFF22C55E).withValues(alpha: 0.16 * p),
    );
    final auraPaint = Paint()
      ..color = const Color(0xFF22C55E).withValues(alpha: 0.22 * p);
    if (!reduceEffects) {
      auraPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    }
    canvas.drawCircle(center, radius * 1.16, auraPaint);

    // 12-petal scalloped rosette badge.
    const scallops = 12;
    final sealPath = Path();
    for (var i = 0; i < scallops; i++) {
      final a1 = (i / scallops) * math.pi * 2;
      final aMid = ((i + 0.5) / scallops) * math.pi * 2;
      final a2 = ((i + 1) / scallops) * math.pi * 2;
      final rIn = radius * 0.88;
      final rOut = radius * 1.08;
      final p1 = Offset(
        center.dx + math.cos(a1) * rIn,
        center.dy + math.sin(a1) * rIn,
      );
      final ctrl = Offset(
        center.dx + math.cos(aMid) * rOut,
        center.dy + math.sin(aMid) * rOut,
      );
      final p2 = Offset(
        center.dx + math.cos(a2) * rIn,
        center.dy + math.sin(a2) * rIn,
      );
      if (i == 0) {
        sealPath.moveTo(p1.dx, p1.dy);
      }
      sealPath.quadraticBezierTo(ctrl.dx, ctrl.dy, p2.dx, p2.dy);
    }
    sealPath.close();

    canvas.drawPath(
      sealPath,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF34D399), Color(0xFF22C55E), Color(0xFF15803D)],
        ).createShader(Rect.fromCircle(center: center, radius: radius * 1.1)),
    );
    canvas.drawCircle(
      center,
      radius * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.25),
    );

    // Crisp animated white checkmark.
    if (p > 0.25) {
      final checkP = ((p - 0.25) / 0.75).clamp(0.0, 1.0);
      final start = Offset(
        center.dx - radius * 0.28,
        center.dy + radius * 0.02,
      );
      final mid = Offset(center.dx - radius * 0.05, center.dy + radius * 0.24);
      final end = Offset(center.dx + radius * 0.31, center.dy - radius * 0.19);
      final checkPath = Path()..moveTo(start.dx, start.dy);
      if (checkP <= 0.45) {
        final t = checkP / 0.45;
        checkPath.lineTo(
          start.dx + (mid.dx - start.dx) * t,
          start.dy + (mid.dy - start.dy) * t,
        );
      } else {
        final t = (checkP - 0.45) / 0.55;
        checkPath.lineTo(mid.dx, mid.dy);
        checkPath.lineTo(
          mid.dx + (end.dx - mid.dx) * t,
          mid.dy + (end.dy - mid.dy) * t,
        );
      }
      canvas.drawPath(
        checkPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.2
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant VerifiedSealPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Confetti burst radiating around the Verified checkmark seal.
class OtpConfettiPainter extends CustomPainter {
  final double progress;

  OtpConfettiPainter({required this.progress});

  static const _particles = [
    (
      angle: -2.6,
      dist: 1.05,
      size: 11.0,
      color: Color(0xFF374151),
      isTri: true,
    ),
    (
      angle: -2.1,
      dist: 1.25,
      size: 9.0,
      color: Color(0xFFEAB308),
      isTri: false,
    ),
    (
      angle: -1.6,
      dist: 0.98,
      size: 10.0,
      color: Color(0xFFD97706),
      isTri: false,
    ),
    (
      angle: -0.95,
      dist: 1.20,
      size: 12.0,
      color: Color(0xFF1F2937),
      isTri: true,
    ),
    (
      angle: -0.35,
      dist: 1.32,
      size: 11.0,
      color: Color(0xFFFACC15),
      isTri: false,
    ),
    (
      angle: 0.25,
      dist: 1.12,
      size: 10.0,
      color: Color(0xFF22C55E),
      isTri: true,
    ),
    (
      angle: 0.95,
      dist: 1.15,
      size: 12.0,
      color: Color(0xFF374151),
      isTri: true,
    ),
    (
      angle: 1.75,
      dist: 1.02,
      size: 9.0,
      color: Color(0xFFEAB308),
      isTri: false,
    ),
    (
      angle: 2.35,
      dist: 1.25,
      size: 11.0,
      color: Color(0xFF1F2937),
      isTri: true,
    ),
    (
      angle: 2.85,
      dist: 1.18,
      size: 10.0,
      color: Color(0xFFF59E0B),
      isTri: false,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0.01) return;
    final center = size.center(Offset.zero);
    final maxR = math.min(size.width, size.height) * 0.44;
    final alpha = (1.0 - (p - 0.6).clamp(0.0, 0.4) / 0.4).clamp(0.0, 1.0);

    for (var i = 0; i < _particles.length; i++) {
      final spec = _particles[i];
      final r = maxR * (0.28 + 0.72 * p) * spec.dist;
      final pos = Offset(
        center.dx + math.cos(spec.angle) * r,
        center.dy + math.sin(spec.angle) * r,
      );
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(spec.angle + p * 1.4);
      final paint = Paint()..color = spec.color.withValues(alpha: alpha);
      if (spec.isTri) {
        final s = spec.size;
        final tri = Path()
          ..moveTo(0, -s * 0.6)
          ..lineTo(s * 0.55, s * 0.5)
          ..lineTo(-s * 0.55, s * 0.5)
          ..close();
        canvas.drawPath(tri, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: spec.size,
              height: spec.size * 0.52,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant OtpConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
