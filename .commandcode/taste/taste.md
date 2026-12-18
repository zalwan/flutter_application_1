# Taste

- Wants user-facing product surfaces — and product-facing identifiers such as the Android package/applicationId — to read as a polished, professional app rather than a school/assignment project: personal author identity and course/assignment markers ("UAS", name, NIM) belong only in a Credits/About section, never in login screens, headers, launcher name, notifications, or the app's package name; likewise developer/debug artifacts (e.g. showing the device's FCM token with a copy button) do not belong on end-user pages such as Profile. Confidence: 0.7

- Wants code free of explanatory comments so it does not read as AI-generated: delete narrative `//`, inline, and file-divider comments (including in gradle/XML/script files), keeping only functional directives such as analyzer `ignore` lines and generated files. Confidence: 0.8

- Corrects work that goes beyond the stated request: when asking for a compliance/requirements check, expects an answer to that question only — no unrequested deliverables (generated PDFs/reports, doc rewrites, rebuilds, installs) and no unrequested file changes; wants such extras confirmed first. Confidence: 0.75
