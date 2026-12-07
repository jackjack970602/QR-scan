# DistortionWavesKit (vendored)

Upstream: https://github.com/Jakubantalik/Libraries.dev
Commit: a1b5bde2fb00fcecc4143f0f1d516f3bb5e5759a
Path: packages/distortion-waves/ports/ios/DistortionWavesKit/Sources/DistortionWavesKit
License: MIT, see LICENSE.

The original SwiftUI implementation and Metal shaders are included directly in
the synchronized app folder so this project needs no package-manager edits.
Only adaptation: ShaderLibrary.bundle(.module) becomes .bundle(.main), because
Xcode compiles the shaders into the application's default.metallib.
Build with Xcode, not swift build. No npm or React runtime is used.
