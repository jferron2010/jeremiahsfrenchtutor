// Dumps the sprite catalog as JSON for the preview renderer.
// Run: dart run tool/dump_sprites.dart > /tmp/sprites.json
// ignore_for_file: avoid_print, avoid_relative_lib_imports

import 'dart:convert';

import '../lib/sprites/sprite_data.dart';

void main() {
  final data = [
    for (final s in spriteCatalog)
      {
        'id': s.id,
        'name': s.name,
        'rarity': s.rarity.label,
        'glow': s.glow,
        'palette': s.palette,
        'grid': s.grid,
      },
  ];
  print(jsonEncode(data));
}
