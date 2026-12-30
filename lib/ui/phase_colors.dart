import 'package:flutter/material.dart';

import '../models/timer_phase.dart';

/// 各階段的主色：專注紅、小歇綠、長休藍。
Color phaseColor(TimerPhase phase) => switch (phase) {
      TimerPhase.focus => const Color(0xFFE53935),
      TimerPhase.shortBreak => const Color(0xFF2E7D32),
      TimerPhase.longBreak => const Color(0xFF1565C0),
    };
