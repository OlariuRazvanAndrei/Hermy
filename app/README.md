# App (Flutter)

## Setup (o singură dată)
1. Instalează Flutter: https://docs.flutter.dev/get-started/install
2. Rulează `flutter doctor` până nu mai sunt erori (Android toolchain inclus)
3. Pe telefon: activează Developer options și USB debugging

## Rulare
```bash
cd app
flutter pub get
flutter run
```

## Ce conține
- Ecranele de goluri (listă, adaugă gol, tab per gol cu progres)
- Chat-ul cu mascota (check-in zilnic)
- Mascota și stările ei (fericită, tristă, neutră, entuziasmată, adormită)
- Notificarea zilnică
- Screen time (Android, permisiunea „Usage access”)

Aplicația nu conține chei API. Toate apelurile la AI trec prin backend.
