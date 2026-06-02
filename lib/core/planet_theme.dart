
import 'package:flutter/material.dart';

enum PlanetType { earth, ice, lava, ocean }

extension PlanetTypeX on PlanetType {
  String get key {
    switch (this) {
      case PlanetType.earth: return 'earth';
      case PlanetType.ice:   return 'ice';
      case PlanetType.lava:  return 'lava';
      case PlanetType.ocean: return 'ocean';
    }
  }

  String get emoji {
    switch (this) {
      case PlanetType.earth: return '🌍';
      case PlanetType.ice:   return '❄️';
      case PlanetType.lava:  return '🌋';
      case PlanetType.ocean: return '🌊';
    }
  }

  String label(bool isTurkish) {
    if (isTurkish) {
      switch (this) {
        case PlanetType.earth: return 'Toprak';
        case PlanetType.ice:   return 'Buz';
        case PlanetType.lava:  return 'Lav';
        case PlanetType.ocean: return 'Su';
      }
    } else {
      switch (this) {
        case PlanetType.earth: return 'Earth';
        case PlanetType.ice:   return 'Ice';
        case PlanetType.lava:  return 'Lava';
        case PlanetType.ocean: return 'Ocean';
      }
    }
  }

  String desc(bool isTurkish) {
    if (isTurkish) {
      switch (this) {
        case PlanetType.earth: return 'Yeşil, verimli, hayat dolu';
        case PlanetType.ice:   return 'Donmuş, gizemli, sessiz';
        case PlanetType.lava:  return 'Ateşli, güçlü, enerjik';
        case PlanetType.ocean: return 'Derin, huzurlu, sonsuz';
      }
    } else {
      switch (this) {
        case PlanetType.earth: return 'Green, fertile, full of life';
        case PlanetType.ice:   return 'Frozen, mysterious, silent';
        case PlanetType.lava:  return 'Fiery, powerful, energetic';
        case PlanetType.ocean: return 'Deep, serene, endless';
      }
    }
  }
}

PlanetType planetTypeFromKey(String? key) {
  switch (key) {
    case 'ice':   return PlanetType.ice;
    case 'lava':  return PlanetType.lava;
    case 'ocean': return PlanetType.ocean;
    default:      return PlanetType.earth;
  }
}

// ─── Renk paleti ─────────────────────────────────────────────────────────────

class PlanetPalette {
  final Color dryBase;
  final Color dryDark;
  final Color wetBase;
  final Color wetDark;
  final Color waterSurface;
  final Color waterDeep;
  final Color vegetation;
  final Color river;
  final Color glowColor;
  final Color accent;      // UI vurgu rengi (buton, progress bar, seçim)
  final Color crackColor;

  const PlanetPalette({
    required this.dryBase,
    required this.dryDark,
    required this.wetBase,
    required this.wetDark,
    required this.waterSurface,
    required this.waterDeep,
    required this.vegetation,
    required this.river,
    required this.glowColor,
    required this.accent,
    required this.crackColor,
  });

  static PlanetPalette of(PlanetType type) {
    switch (type) {
      case PlanetType.earth:
        return const PlanetPalette(
          dryBase:      Color(0xFF8D6E63),
          dryDark:      Color(0xFF5D4037),
          wetBase:      Color(0xFF66BB6A),
          wetDark:      Color(0xFF388E3C),
          waterSurface: Color(0x994FC3F7),
          waterDeep:    Color(0xCC0288D1),
          vegetation:   Color(0xFF66BB6A),
          river:        Color(0xFF81D4FA),
          glowColor:    Color(0x5566BB6A),
          accent:       Color(0xFF4FC3F7),
          crackColor:   Color(0x33000000),
        );
      case PlanetType.ice:
        return const PlanetPalette(
          dryBase:      Color(0xFFB0BEC5),
          dryDark:      Color(0xFF546E7A),
          wetBase:      Color(0xFFE3F2FD),
          wetDark:      Color(0xFF90CAF9),
          waterSurface: Color(0xAAB3E5FC),
          waterDeep:    Color(0xCC4FC3F7),
          vegetation:   Color(0xFFB3E5FC),
          river:        Color(0xFFE1F5FE),
          glowColor:    Color(0x66B3E5FC),
          accent:       Color(0xFF90CAF9),
          crackColor:   Color(0x44FFFFFF),
        );
      case PlanetType.lava:
        return const PlanetPalette(
          dryBase:      Color(0xFF3E1A00),
          dryDark:      Color(0xFF1C0900),
          wetBase:      Color(0xFFBF360C),
          wetDark:      Color(0xFF7F0000),
          waterSurface: Color(0xAAFF7043),
          waterDeep:    Color(0xCCDD2C00),
          vegetation:   Color(0xFFFF8A65),
          river:        Color(0xFFFFCCBC),
          glowColor:    Color(0x66FF5722),
          accent:       Color(0xFFFF5722),
          crackColor:   Color(0x55FF3D00),
        );
      case PlanetType.ocean:
        return const PlanetPalette(
          dryBase:      Color(0xFF1A237E),
          dryDark:      Color(0xFF0D1642),
          wetBase:      Color(0xFF00838F),
          wetDark:      Color(0xFF006064),
          waterSurface: Color(0xAA00BCD4),
          waterDeep:    Color(0xCC004D56),
          vegetation:   Color(0xFF4DD0E1),
          river:        Color(0xFFB2EBF2),
          glowColor:    Color(0x5500BCD4),
          accent:       Color(0xFF00BCD4),
          crackColor:   Color(0x331A237E),
        );
    }
  }
}