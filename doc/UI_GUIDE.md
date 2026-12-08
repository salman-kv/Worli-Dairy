# Guide for building a role's screens

Read this first. Read `doc/PLAN.md` too. The assignment text is in `doc/Mobile Engineer Take-Home_ Worli Dairy App.txt`.

## Architecture: MVC with BLoC (use Cubit)
- **Model**: `lib/models/*` and `lib/repositories/*` (already written; they talk to Firestore).
- **View**: widgets in `lib/features/<role>/view/`.
- **Controller**: a Cubit (from `flutter_bloc`) in `lib/features/<role>/cubit/`. A Cubit holds one immutable state class (use `Equatable`), subscribes to repository streams in its constructor, and cancels them in `close()`.
- Create Cubits with `BlocProvider` near the screen. Get repositories with `context.read<CustomerRepository>()` etc. (they are provided in `lib/main.dart`).
- Business rules live in `lib/core/*` (pure functions, already tested). Call them; do not copy the logic into widgets.

## Rules
- Code must be SIMPLE and easy to read. Short files (aim for under 300 lines), clear names, a short plain comment above each class saying what it is for. No clever abstractions, no extra packages unless essential.
- Only edit files in YOUR role folder `lib/features/<role>/`. You may ADD methods to your own repository file (named in your task). Do not change existing methods, models, `core/`, `main.dart`, `theme.dart`, `services.dart` or other roles' files. If you need a change there, say so in your final report instead.
- Do not run `git`. Do not run the app (no emulator is available to you). Verify with `flutter analyze lib` (run inside `D:\Worli Dairy\app`) and fix everything in your files. Run `flutter test` once at the end too.
- Time: all business days are IST day ids like "2026-12-09". Use `IstTime` and pass `DateTime.now()` as `now`. Never use the device time zone for business rules. Get `DairySettings` from `CatalogRepository.watchSettings()`.
- Styling: use `AppColors` and the theme in `lib/core/theme.dart`, `rupees()` and `prettyDay()` from `lib/core/format.dart`. Warm, calm, uncluttered, big readable text, rounded cards, good spacing, friendly empty states, loading states and error messages (SnackBars) for every action. It should feel simple and polished.
- Every action that can fail (cutoff, network) must show a clear message to the user.
- Demo data (seeded later): consumer 9000000001 (active), 9000000099 (new, no subscription), rider 9100000001 and 9100000002, admin 9200000001. Products include Cow Milk 500 ml Rs 60.
- Logout: dispatch `LogoutPressed()` to `AuthBloc` (`lib/features/auth/bloc/auth_bloc.dart`).
- Keep the placeholder shell file name and class name (`ConsumerShell`, `RiderShell`, `AdminShell`, each taking `Profile profile`). Replace its contents.
- The business context: milk is delivered 5 to 7 AM. Orders for tomorrow lock at 8 PM IST (changes after that apply from the day after tomorrow, and the UI must say so clearly). Riders are locked out at 7 AM IST. Payments are a mock of Razorpay test mode.

## Final report
Reply in under 150 words: what you built, files added, anything you could not finish, and any change you need outside your folder.
