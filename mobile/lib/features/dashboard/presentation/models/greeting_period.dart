import 'package:flutter/material.dart';

enum GreetingPeriod {
  morning,
  afternoon,
  evening,
  night;

  static GreetingPeriod fromDateTime(DateTime dt) {
    final hour = dt.hour;
    final minute = dt.minute;
    final totalMinutes = hour * 60 + minute;

    // 05:00 - 10:59 (300 - 659 mins)
    if (totalMinutes >= 300 && totalMinutes < 660) {
      return GreetingPeriod.morning;
    }
    // 11:00 - 14:59 (660 - 899 mins)
    else if (totalMinutes >= 660 && totalMinutes < 900) {
      return GreetingPeriod.afternoon;
    }
    // 15:00 - 18:29 (900 - 1109 mins)
    else if (totalMinutes >= 900 && totalMinutes < 1110) {
      return GreetingPeriod.evening;
    }
    // 18:30 - 04:59
    else {
      return GreetingPeriod.night;
    }
  }

  String get greetingText {
    switch (this) {
      case GreetingPeriod.morning:
        return 'Selamat pagi,';
      case GreetingPeriod.afternoon:
        return 'Selamat siang,';
      case GreetingPeriod.evening:
        return 'Selamat sore,';
      case GreetingPeriod.night:
        return 'Selamat malam,';
    }
  }

  String get greetingTitle {
    switch (this) {
      case GreetingPeriod.morning:
        return 'Selamat Pagi';
      case GreetingPeriod.afternoon:
        return 'Selamat Siang';
      case GreetingPeriod.evening:
        return 'Selamat Sore';
      case GreetingPeriod.night:
        return 'Selamat Malam';
    }
  }

  IconData get icon {
    switch (this) {
      case GreetingPeriod.morning:
        return Icons.wb_twilight_rounded;
      case GreetingPeriod.afternoon:
        return Icons.wb_sunny_rounded;
      case GreetingPeriod.evening:
        return Icons.wb_sunny_outlined;
      case GreetingPeriod.night:
        return Icons.nightlight_round;
    }
  }

  Color get iconColor {
    switch (this) {
      case GreetingPeriod.morning:
        return const Color(0xFFF59E0B); // Amber
      case GreetingPeriod.afternoon:
        return const Color(0xFFEAB308); // Golden Yellow
      case GreetingPeriod.evening:
        return const Color(0xFFF97316); // Orange Sunset
      case GreetingPeriod.night:
        return const Color(0xFF818CF8); // Indigo Night
    }
  }

  String get assetPath => getAssetPath();

  String getAssetPath({bool isRainy = false, bool isHeavyRain = false}) {
    // 1. Kondisi Hujan Lebat: Menggunakan 2 image khusus sesuai pembagian waktu
    // - Pagi & Siang -> Prakira_hujan_pagisiang.jpg
    // - Sore & Malam -> Prakira_hujan_soremalam.jpg
    if (isHeavyRain) {
      switch (this) {
        case GreetingPeriod.morning:
        case GreetingPeriod.afternoon:
          return 'assets/images/banners/Prakira_hujan_pagisiang.jpg';
        case GreetingPeriod.evening:
        case GreetingPeriod.night:
          return 'assets/images/banners/Prakira_hujan_soremalam.jpg';
      }
    }

    // 2. Kondisi Gerimis (isRainy = true, isHeavyRain = false) atau Cuaca Normal (Cerah):
    // "jika gerimis pakai banner yang ada sekarang"
    switch (this) {
      case GreetingPeriod.morning:
        return 'assets/images/banners/banner_pagi.jpg';
      case GreetingPeriod.afternoon:
        return 'assets/images/banners/banner_siang.jpg';
      case GreetingPeriod.evening:
        return 'assets/images/banners/banner_sore.jpg';
      case GreetingPeriod.night:
        return 'assets/images/banners/banner_malam.jpg';
    }
  }

  String? getRemoteUrl(Map<String, String>? remoteUrls) {
    if (remoteUrls == null) return null;
    return remoteUrls[name];
  }
}

