The mascot is drawn in code (`lib/widgets/mascot_painter.dart`), one drawing for all five
states (happy, sad, neutral, excited, sleepy), so this folder is empty on purpose.
To swap in real art later (PNG / Lottie), only `MascotView` changes; register the files in
pubspec.yaml under flutter/assets.
