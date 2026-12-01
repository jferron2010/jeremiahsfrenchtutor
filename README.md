# French Writing Tutor

French tutor for Jeremiah, grades 7 and 8, Ontario curriculum, writing focus, with reading comprehension and vocabulary. Personal family use only. Fully offline, no accounts, no ads, no sign in.

## Use it

Web, any desktop browser: https://jferron2010.github.io/jeremiahsfrenchtutor/

Android: install the release APK from the `app-release` artifact of the Build APK workflow, or from `~/workspace/your_files/French-Writing-Tutor-v1.0.0.apk`.

## Build

Flutter 3.50.1, JDK 17. Always run `export TMPDIR="$HOME/workspace/.tmp"` before flutter commands.

Android release APK: `flutter build apk --release` (signed with the release keystore, see the build notes).

Web release: `flutter build web --release --base-href /jeremiahsfrenchtutor/`

## Notes

Full build notes, curriculum expectations, and test results: `~/workspace/goals/french-writing-tutor-app/build-notes-v1.0.0.md`
