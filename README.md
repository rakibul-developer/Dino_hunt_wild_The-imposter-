# Dino_hunt_wild_The-imposter-

Dino Hunt Wild 0.9 is a landscape Android dinosaur hunting game. One player is the impostor. The hunter who lands the final hit wins. The impostor wins by surviving the timer or eliminating the hunters.

## Android 0.9 test build

The 0.9 APK uses the same package and test certificate as 0.8. Install over 0.8 to keep your local profile. Older 0.7 installs remain separate. The test APK uses the previous Android runtime and QR bridge with newly exported 4.8 game resources and the 0.8 test signature. A clean SDK build is described below.

On the home screen tap SMOOTH to cycle through BALANCED, HD and back. Smooth uses a terrain shade map and adaptive resolution. Balanced adds short-range shadows. Both target 30 FPS. HD raises the cap to 60 and adds 2x MSAA. These are caps, not phone benchmarks. Bite contact at 310 ms drives the jaw close, with third-person recoil on a hit. Rain affects ground reflectivity and wind.

## Dragon combat

- Hold BITE to chain a bite, a wide claw swipe and a shorter heavy kick. Kicks push targets back. The private name rule still applies only to bites.
- Tap your power button or press E. Its label counts down until ready. Aim breath and bolts ahead. Sky takes off outdoors, moves faster and avoids ground melee for four seconds. Ranged attacks can still hit it.
- In Solo use DRAGON / ? on the drop map. In Friends the host toggles DRAGONS / RANDOM to CHOOSE in room settings. Pick from the lobby before the host starts. Returning to RANDOM clears everyone's picks.
- Random assignments use a shuffled deck without repeats. Explicit picks can match. The host resolves all picks, damage and cooldowns. All peers need 0.9.
- The ten variants share the original body mesh, with articulated arms, crests and power effects. The Unreal prototype remains separate.

| Dragon | Power | Recharge |
| --- | --- | --- |
| Ember | Fire breath in a 12 m cone | 13 s |
| Sky | Flight for 4 s | 18 s |
| Frost | Slow targets for 3 s | 12 s |
| Stone | Half damage for 5 s | 17 s |
| Bloom | Recover up to 35 HP | 20 s |
| Gale | Speed boost for 4 s | 12 s |
| Storm | Single lightning strike within 18 m | 15 s |
| Quake | Knock back nearby enemies within 6 m | 14 s |
| Fang | Drain health within 8 m | 16 s |
| Solar | Extra melee damage for 5 s | 18 s |

## Play

- **Solo + Bots** lets you select a drop location, role and match length.
- **Play With Friends** supports 2–10 players (including the host) on a trusted local Wi-Fi network. One device hosts. Other players select **Nearby Rooms** and enter the PIN, or scan the private invite in the app. The host approves each player in **Requests**.
- Use version 0.9 on every device. Multiple hosts can run independent rooms on the same network. Each uses a pair of UDP ports in 24751–24770. Guest networks with client isolation may prevent connections. Keep the host active. No public matchmaking server is included.
- The creator is the **Host / Admin**. Under **Settings** choose a room name, six-digit PIN and player limit including the host. You can start at two players without filling all seats. Names must be unique within the room, including pending requests. Changing the PIN invalidates pending requests and updates the QR invite.
- Each player sees their own drop selection. The host device processes all drops to run the simulation. The game sends live positions once play starts. This is a trusted LAN game, not protection against modified clients.
- **Normal** uses the host’s chosen skin for everyone. **Player Colors** assigns distinct colors to human players and gray to AI. **Bite Names** optionally shows a three-second attacker and target label to those two players. Spectators can cycle through surviving players with **Next**.
- A glowing blue wall and a cyan radar arc mark the shrinking playable area. The zone readout shows metres to its edge.
- Swipe to look, use the joystick to move and hold Bite within four metres. Wild kills earn one coin and rival kills earn ten. Profiles and purchases stay on the device.

## Project layout

| Directory | Contents |
| --- | --- |
| godot | Main game, scenes, GDScript, shaders, models, audio, fonts and Android export preset |
| android/dino | Android camera bridge and reader for private invitations |
| scripts | QR table generator and Android build script |
| tests | Headless gameplay and local room test |
| unreal/DinoHunt | Separate Unreal Engine 5.6 C++ starter, with its own guide and smaller feature set |

## Run and test

Import `godot/project.godot` with Godot 4.8 stable. Controls are designed for touch. For a desktop test without a phone, run these commands from the repository root in an isolated test profile. The smoke test writes game preferences and uses local UDP sockets.

```sh
cd godot
godot --headless --import
godot --headless -s ../tests/smoke.gd
godot --headless -s ../tests/rooms.gd
godot --headless -s ../tests/capacity.gd
godot --headless -s ../tests/visual.gd
godot --headless -s ../tests/dragons.gd
```

Check for PASS in all five runs. The visual test checks state and timing without a GPU. The rooms test runs two independent matches on loopback and checks admission, modes, private labels and spectating. The smoke test starts a solo session, checks lobby admission and minimum player count, runs a three-player loopback match and checks the final hit and reward.

## Build Android

Install the Godot 4.8 Android release template and configure Android and Java SDK paths in the editor. Use JDK 17, Android SDK platform 36, build-tools 36.1.0, Python 3, Bash, zip and unzip. Set ANDROID_HOME to the SDK path and put godot and javac on PATH. From the repository root run

```sh
bash scripts/android.sh
```

The script compiles the Java scanner, adds it to the exported APK and aligns the package. Set KEYSTORE to your own keystore path for a signed APK. Without KEYSTORE the output is build/unsigned.apk. Signing credentials are excluded. A new signing key cannot update an installation signed with the original test key.

## Source history

This is an editable reconstruction of the 0.6 game. GDScript was recovered from the exported build, with formatting regenerated. Some imported textures were restored as PNG. Shared WAVs and two textures came from the Unreal starter. The Android Java bridge, build configuration and tests were recreated. A byte-identical APK is not expected. The 0.6.1 Android build passed package signing and alignment checks. Physical device and camera testing remain outstanding. The Unreal starter has separate standalone rules tests and has not been built in the Unreal Editor.

Engine and font notices are under godot/art.

## Project workflow

After testing requested game changes, push them to the [main branch](https://github.com/rakibul-developer/Dino_hunt_wild_The-imposter-/tree/main) and verify the published files.
