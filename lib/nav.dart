import 'package:flutter/foundation.dart';

/// Tiny global used by screens to switch the bottom-navigation tab.
/// 0 = Home, 1 = Plans, 2 = Run, 3 = Workouts, 4 = Profile
class Nav {
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
}
