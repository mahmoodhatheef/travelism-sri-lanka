import 'package:flutter/material.dart';

/// Turns the icon names stored in culture_guide.json and the rainy-day
/// option types into Material icons.
class GuideIcons {
  GuideIcons._();

  static IconData byName(String name) => switch (name) {
        'checkroom' => Icons.checkroom,
        'do_not_step' => Icons.do_not_step,
        'temple_buddhist' => Icons.temple_buddhist,
        'temple_hindu' => Icons.temple_hindu,
        'church' => Icons.church,
        'mosque' => Icons.mosque,
        'pan_tool' => Icons.pan_tool_outlined,
        'dark_mode' => Icons.dark_mode_outlined,
        'photo_camera' => Icons.photo_camera_outlined,
        'groups' => Icons.groups_outlined,
        'rice_bowl' => Icons.rice_bowl_outlined,
        'egg' => Icons.egg_outlined,
        'restaurant' => Icons.restaurant_outlined,
        'ramen_dining' => Icons.ramen_dining_outlined,
        'soup_kitchen' => Icons.soup_kitchen_outlined,
        'local_drink' => Icons.local_drink_outlined,
        'icecream' => Icons.icecream_outlined,
        'set_meal' => Icons.set_meal_outlined,
        'park' => Icons.park_outlined,
        'landscape' => Icons.landscape_outlined,
        'pets' => Icons.pets_outlined,
        'eco' => Icons.eco_outlined,
        'water' => Icons.water_outlined,
        'block' => Icons.block,
        'storefront' => Icons.storefront_outlined,
        'hiking' => Icons.hiking,
        'cloud' => Icons.cloud_outlined,
        'directions' => Icons.directions_outlined,
        'health_and_safety' => Icons.health_and_safety_outlined,
        'payments' => Icons.payments_outlined,
        'offline_pin' => Icons.offline_pin_outlined,
        _ => Icons.info_outline,
      };

  /// Icon and label for a rainy-day option type.
  static IconData rainyType(String type) => switch (type) {
        'museum' => Icons.museum_outlined,
        'cultural' => Icons.account_balance_outlined,
        'food' => Icons.restaurant_outlined,
        'wellness' => Icons.spa_outlined,
        'outdoor' => Icons.wb_cloudy_outlined,
        'tip' => Icons.warning_amber_outlined,
        _ => Icons.roofing_outlined,
      };

  static String rainyTypeLabel(String type) => switch (type) {
        'museum' => 'Museum',
        'cultural' => 'Cultural site',
        'food' => 'Food & cafes',
        'wellness' => 'Wellness',
        'outdoor' => 'Short visit (light rain only)',
        'tip' => 'Safety advice',
        _ => 'Indoor activity',
      };
}
