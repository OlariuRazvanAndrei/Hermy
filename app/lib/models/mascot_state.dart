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

  /// Short Romanian description, for screen readers and the onboarding.
  String get label {
    switch (this) {
      case MascotState.happy:
        return 'fericită';
      case MascotState.sad:
        return 'tristă';
      case MascotState.neutral:
        return 'liniștită';
      case MascotState.excited:
        return 'entuziasmată';
      case MascotState.sleepy:
        return 'adormită';
    }
  }

  /// Text-only fallback (e.g. in notifications). On screen the mascot is
  /// drawn by `MascotView`.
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
}
