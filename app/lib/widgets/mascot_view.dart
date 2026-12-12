import 'package:material_ui/material_ui.dart';

import '../models/mascot_state.dart';

/// Shows the mascot in one of its states. Until the real art exists in
/// `assets/mascot/<state>.png` we draw the placeholder emoji, so nobody is
/// blocked waiting for the drawings.
class MascotView extends StatelessWidget {
  const MascotView({super.key, required this.state, this.size = 96, this.message});

  final MascotState state;
  final double size;

  /// Optional line the mascot says under the image.
  final String? message;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(state.emoji, style: TextStyle(fontSize: size * 0.5)),
        ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
        ],
      ],
    );
  }
}
