name: Build Redat APK
on:
  push:
  workflow_dispatch:
jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: write
    steps:
      - uses: actions/checkout@v4
      - name: Create the project
        run: |
          for n in 1 2 3 4; do
            if [ ! -f "setup$n.sh" ]; then echo "::error::setup$n.sh is missing. Add it, then run this workflow again."; exit 1; fi
            bash "setup$n.sh"
          done
      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"
      - uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: "8.11.1"
      - name: Reuse the same signing key so updates install over the old app
        uses: actions/cache@v4
        with:
          path: ~/.android/debug.keystore
          key: redat-debug-keystore-v1
      - name: Build
        run: gradle :app:assembleDebug --no-daemon --stacktrace
      - run: cp app/build/outputs/apk/debug/app-debug.apk Redat.apk
      - uses: actions/upload-artifact@v4
        with:
          name: Redat-apk
          path: Redat.apk
      - name: Publish to Releases (easy download on your phone)
        continue-on-error: true
        env:
          GH_TOKEN: ${{ github.token }}
        run: |
          gh release create "build-${{ github.run_number }}" Redat.apk \
            --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
            --title "Redat build ${{ github.run_number }}" \
            --notes "Open this page on your phone and tap Redat.apk to install."
