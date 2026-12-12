The mascot: an original hamster holding a sprout, generated with Gemini and cut into
aligned 512×512 transparent WebP files (same size and position in every file, feet on
the same line). `lib/widgets/mascot_view.dart` picks the file and adds all the motion.

- Moods (from the backend): `neutral`, `happy`, `excited`, `sad`, `sleepy`, each with a
  `_blink` version (eyes closed).
- Reactions (from the app): `tapped`, `thinking`, `listening`, `shy`, `talking`.

To replace a picture keep the same name, size (512×512) and position, then run
`flutter test test/mascot_view_test.dart`.
