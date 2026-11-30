# Pepel Kingdoms 2 — Godot port

This repository is the starting point for the Godot 4 rewrite of [Pepel-Kingdoms](https://github.com/cTaPblu25rus/Pepel-Kingdoms). It currently contains a small runnable prototype scaffold, **not a completed port**. Original game code, assets, save data, and APKs have not yet been copied; the source repository is large and includes binary art/audio/video files that need a Git clone or archive transfer rather than individual text-file commits.

## Open and run

1. Install Godot 4.3 or later.
2. Import `project.godot` in Godot and press **F6/F5** to run.
3. Move with WASD/arrow keys or tap/click a destination. **F12** toggles the creator panel in debug builds.

The prototype uses placeholder pixel shapes. The next porting milestone is to bring over the original project assets and gameplay/data systems, then replace these placeholders while preserving the original credits and asset notices.

## PixelFX

The requested [patch-gg/pixelfx](https://github.com/patch-gg/pixelfx) project is a JavaScript Canvas effects library, not a Godot addon. Its MIT-licensed effects need to be recreated for Godot (GDScript/GPUParticles2D/shaders) or run through a carefully isolated web integration; it cannot be dropped into a native Godot APK as-is. The intended approach is a native Godot port of selected effects, with attribution/license notice retained if any source code is adapted.

## Android test APK

An APK can be exported after Android build tooling is configured (Godot export templates, Android SDK/JDK, and an Android export preset). Creator/test tools should be compiled only into a clearly marked creator build and must not expose destructive or privileged actions in a public release. No APK is included yet.

## Trailer

A final gameplay trailer requires a completed, running build and recorded gameplay footage. This scaffold does not include a rendered trailer video; a trailer can be produced after the game and its scenes are implemented.
