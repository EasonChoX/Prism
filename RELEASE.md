# Prism 3.0 (74) · Apple silicon source candidate

Based on the saved Build 73 source and the Build 64 library design. This kit includes the prior runtime modules and the updated diagnostic script. No native binary, live account deployment, public release or notarization was produced in this environment. Local ad hoc signing takes place during the Mac build.

Keep the last working app and a current backup. Quit Steam, games and previous versions before updating. The shared installation retains its original identifier and saves. Removing an entry hides it in this version. Versions before Build 70 cannot read the removed-game archive, and editing the library in earlier versions can drop newer preferences. A dedicated environment requires another Steam sign-in and game installation. It is a separate prefix, not a security boundary.

Verify a fresh launch and an upgraded library. Check one Steam button, settings-only submission, selection, favorites, search, long titles, play time, transfers and the install/play/stop transitions across two games. Test cancellation and an interrupted network download with a valid and a corrupt partial. Test storage on an external disk with multiple local manifests and a missing executable. Confirm account-unavailable and offline behavior before testing a separate service.

Run the cases in matrix74.csv on M1, M2 and M4 with three cold starts. Record the actual renderer, graphics output, input, saves and exit. Check the engine rules in COMPATIBILITY.md. Include the manual-mode, automatic-mode, early-failure, explicit stop, stale key, protected launch, denied Wine permission and all-candidates-rejected cases.

Run python3 verify56.py, bash check-source.sh, PRISM_CLEAN_TEST=1 bash test.sh and node Cloud/test.mjs. Optional bash smoke69.sh reads real host counters, checks the current environment and queries the Steam catalog. To rebuild from sources follow README.md and run bash build-local.sh. The source distribution in Inputs contains launcher-and-patches.zip. Compilers and pinned upstream downloads are still needed. Do not publish the workspace, captures, logs or credentials.

On a logged-in Mac run `bash library-test70.sh` to test the isolated SwiftUI migration and removal cycle. With a local Prism.app build, run `PRISM_TEST_COPY=1 bash smoke69.sh` to also verify a rollback copy and rejection of a modified resource. The smoke test makes two public Steam requests.

## Build 74 checks

Run python3 Cloud/local-test.py with Wrangler 4 available to exercise the local Worker, a disposable D1 and the Swift registration flow. The temporary mail sink accepts only synthetic messages. No DNS records or remote data stores are needed. See Cloud/README.md for configuration boundaries.

From the MacBuild root run Test-Prism.command and Build-Prism.command. Keep the new Finder ZIP and matching Inputs archive together for any future distribution. See THIRD_PARTY.md. Review signing and release readiness first.

## Public DMG
After build-local.sh run bash make-dmg.sh dist on macOS. Manual runs and release/prism-3.0 builds create an artifact without publishing. A push to main on EasonChoX/Prism with the exact commit message `Release Prism 3.0 (Build 74)` publishes v3.0 after successful tests, packaging and checksum verification. Existing tags are never replaced. For v3.0 attach the DMG, Finder ZIP, GitHub ZIP, Inputs ZIP and Prism-3.0-B74-SHA256SUMS.txt from the same build. Use RELEASE-NOTES.md as the release body. Verify the tag, repository and links before publishing.
