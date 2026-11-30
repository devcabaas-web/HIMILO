# HIMILO — Realistic 3D Multiplayer Open-World Roleplay Game

**Phase 1: Playable 3D Prototype**

HIMILO is an open-world roleplay game built with Godot 4, targeting Android. This repository contains the first playable milestone: a 3D city environment with a third-person player controller, a drivable vehicle, PBR materials, and mobile touch controls.

## Project Structure

```
HIMILO/
├── project.godot              # Godot 4 project configuration
├── export_presets.cfg         # Android export settings
├── icon.svg                   # App icon
├── scenes/
│   ├── main.tscn              # Main scene (world, player, vehicle, lighting)
│   ├── player.tscn            # Third-person player scene
│   └── vehicle.tscn           # Drivable vehicle scene
├── scripts/
│   ├── main.gd                # Main controller (day/night, UI, orchestration)
│   ├── player.gd              # Third-person character controller
│   ├── vehicle.gd             # Vehicle physics controller
│   ├── city_builder.gd        # Procedural city environment generator
│   └── touch_controls.gd      # Mobile virtual joystick + camera + buttons
├── materials/
│   ├── asphalt.tres           # PBR asphalt (rough, noise-textured)
│   ├── concrete.tres          # PBR concrete
│   ├── metal.tres             # PBR brushed metal
│   ├── car_paint.tres         # PBR metallic car paint with clearcoat
│   ├── glass.tres             # PBR transparent glass
│   ├── rubber.tres            # PBR tire rubber
│   ├── skin.tres              # PBR skin with subsurface scattering
│   ├── fabric_denim.tres      # PBR denim fabric
│   ├── building_glass.tres    # PBR building windows
│   └── road_line.tres         # PBR road markings
└── .github/workflows/
    └── build.yml              # GitHub Actions: automated APK build
```

## Requirements

- **Godot 4.3+** (stable) — [download](https://godotengine.org/download)
- **Android SDK 35** + **NDK r27c** (for local export)
- **OpenJDK 17+**

## Building the APK

### Option A: Local (requires a computer)

1. Install Godot 4.3+ on Windows, Mac, or Linux
2. Open the `HIMILO/` directory in Godot
3. Go to **Project > Export**
4. Select **Androd** preset
5. Configure Android SDK/NDK paths in Editor Settings
6. Click **Export Project**

### Option B: Cloud Build (GitHub Actions — :no computer needed)

1. Push this repository to GitHub
2. GitHub Actions automatically builds the APO on every push
3. Download the APK from the **Actions** tab → **HIMILO-APK** artifact
4. The APK is retained for 30 days

### Option C: Cloud VM (Codespaces / Cloud Shell)

1. Open this repo in GitHub Codespaces (free tier: 60 hrs/month)
2. Install Godot 4.3 + Android SDK in the VM
3. Export APK from the command line

## Controls

### Desktop
| Input | Action |
|-------|--------|
| WASD | Move |
| Mouse | Camera look |
| Space | Jump / Handbrake (in vehicle) |
| F | Enter/Exit vehicle |
| E | Interact |
| T | Toggle day/night cycle |

### Mobile
| Input | Action |
|-------|--------|
| Left joystick | Move / Steer |
| Right drag | Camera look |
| E button | Interact |
| F button | Enter/Exit vehicle |
| ↑ button | Jump |
| 🚗 button | Enter/Exit vehicle |
| GAS/BRAKE | Vehicle pedals (when driving) |

## Technical Details

- **Renderer:** Mobile (GLES3/Vulkan)
- **Target:** Android 8+ (API 26), 64-bit ARM + ARMv7
- **Physics:** 60 Hz
- **Materials:** All PBR (metallic/roughness workflow)
- **Lighting:** Directional sun + omni street lights + procedural sky
- **Meshes:** Procedural (composed from multiple primitive shapes with PBR materials — not single primitives; designed to be replaced by GLTF assets)
- **Day/night:** Full cycle with sun rotation, color, and intensity changes

## Known Limitations

- Character and vehicle meshes are **procedural prototypes**, not production GLTF models. They are composed of multiple shapes with PBR materials, not single primitives, but they are not photorealistic.
- No multiplayer networking yet (Phase 2).
- No persistent world, accounts, economy, or jobs yet (Phases 3–5).
- The Godot Android editor is experimental; local export from a phone is not reliable.
- APK has not been built or tested — the GitHub Actions workflow will produce the first APK.

## Roadmap

| Phase | Scope | Status |
|-------|-------|--------|
| 1 | Single-player 3D prototype | 🔨 This milestone |
| 2 | Multiplayer + server | ⏳ Planned |
| 3 | Accounts, world persistence | ⏳ Planned |
| 4 | Vehicles, properties, economy | ⏳ Planned |
| 5 | Full RPG + admin dashboard | ⏳ Planned |

## License

MIT — see LICENSE file.
