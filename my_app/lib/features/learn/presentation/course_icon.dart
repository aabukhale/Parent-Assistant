import 'package:flutter/material.dart';

IconData courseIcon(String? key) => switch (key) {
  'favorite' => Icons.favorite_rounded,
  'savings' => Icons.savings_rounded,
  'code' => Icons.code_rounded,
  _ => Icons.school_rounded,
};
