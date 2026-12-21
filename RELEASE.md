# Prism 2.4 · Build 63

Run bash build-local.sh from the source root on an Apple silicon Mac. No prior Prism app, Steam library, account or Apple developer credentials are inputs. Use a path without whitespace for Wine. Build directories are retained under .build for inspection. Only share the reviewed source tree. Never publish .build, logs or the entire workspace.

The Actions package job runs for private repository main pushes and manual dispatch only. Check its logs and extracted ZIP, the bundled notices and the matching source archives before considering publication. Public pushes and pull requests run launcher checks only. A prior green check does not cover this job.

The app uses ad hoc signing. No Developer ID signature or Apple notarization. Test cold install, upgrade and rollback with a backup on a separate account. Exit all games and Steam first. Build-specific hashes may trigger runtime repair. Do not alternate builds during testing. Existing saves and Steam paths are unchanged. Compatibility of individual games remains unverified.

The version stays 2.4 (63). Previously downloaded 2.4 clients will not see a higher version. Identify this candidate by its ZIP SHA-256.

Publication gate: keep binary packaging private until the Gcenx fallback DLL corresponding source, DXMT shader and other bundled runtime provenance and applicable redistribution obligations are resolved. Verify both ZIP checksums, included notices, and Git history/privacy before publishing.
