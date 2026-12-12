/// The mascot's states. The backend decides which one to send (see `/stats`),
/// the app only displays it.
enum MascotState {
  happy,
  sad,
  neutral,
  excited,
  sleepy;

  String get wire => name;

  static MascotState fromWire(dynamic value) {
    for (final state in MascotState.values) {
      if (state.name == value) return state;
    }
    return MascotState.neutral;
  }

  /// Placeholder until the real mascot art lands in `assets/mascot/`.
  String get emoji {
    switch (this) {
      case MascotState.happy:
        return '😊';
      case MascotState.sad:
        return '😢';
      case MascotState.neutral:
        return '🙂';
      case MascotState.excited:
        return '🤩';
      case MascotState.sleepy:
        return '😴';
    }
  }

  /// Asset path each state will use once the art exists.
  String get assetPath => 'assets/mascot/$name.png';
}
