# Player movement, controls and gameplay UX — implementation plan

## Goal
Improve the existing Aetherwild player controller and Android-first HUD without redesigning Mosslight Valley, changing the third-person perspective, or replacing the current avatar and survival systems.

## Control layout
- Left thumb: floating virtual joystick that starts at the touch point, clamps inside the left movement zone, and returns to its parked position on release.
- Right thumb: drag the unobstructed right half to orbit the third-person camera. GUI buttons receive touch first.
- Essential HUD: contextual ACTION/GATHER/DRINK, JUMP, SPRINT, BAG and TOOLS.
- Tools tray: crafting, torch, eating and construction actions grouped behind TOOLS to reduce permanent screen clutter.
- Keyboard: WASD/arrows, E, Space, I, T, Shift and F5.
- Controller: left stick movement, right stick camera, A jump, X interact, Y/Start bag, B tools and L3 sprint.

## Controller behavior
- Camera-relative movement, normalized diagonals, acceleration/deceleration and reduced air control.
- Exponential, frame-rate-independent character turning.
- Short jump buffer and coyote window; jump still consumes stamina.
- Sprint drains stamina only while moving and stamina recovers when sprint is inactive.
- Touch and right-stick camera input share sensitivity and the existing safe pitch clamp.
- Menus clear held touch state and pause the player until closed.

## UX and feedback
- Keep core movement and action controls visible while moving optional craft/build/consumable controls into a dedicated tray.
- Context prompt and primary action label are driven by the same interaction ray and nearby-water check.
- Buttons expose keyboard/controller focus and opening an overlay selects its first actionable button.
- Preserve all existing inventory, save, crafting, construction and survival functionality.

## Acceptance checks
1. Godot 4.7.2 import and GDScript parse succeed.
2. A left-side touch moves the real CharacterBody3D camera-relative; release clears movement.
3. A second finger can orbit the camera without stealing the joystick; GUI touches never become camera-look input.
4. Controller left/right sticks and face/shoulder actions work when connected.
5. Sprint is stamina-gated; diagonal movement is capped; start/stop and turning are smooth.
6. Buffered/coyote jump works without bypassing stamina.
7. Inventory/tools overlays pause world simulation, clear held touch input and resume cleanly.
8. All craft/build/eat/torch actions remain accessible; contextual prompt matches ACTION.
9. Validate on Poco X3 NFC for thumb reach, safe-area clipping, legibility, camera comfort and actual play feel.

## QA boundary
Automated tests validate parsing, initialization and deterministic control logic. They cannot prove real touchscreen ergonomics or rendered visual quality. Physical-device QA remains open until an on-device play session and screenshot/video are reviewed.
