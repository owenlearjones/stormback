# Stormback

**[Play it in your browser](https://owenlearjones.github.io/stormback/)** on a phone, tablet or computer. Nothing to install.

![Stormback](docs/menu.png)

A stylised low-poly island survival game made with Godot 4.8 and Jolt physics. All models, terrain and sounds are made by code.

- **On a phone:** hold it sideways. Drag on the left to move and on the right to look. Buttons appear when you can use them.
- **To edit it:** open `project.godot` in Godot 4.8 and press F5.
- **Goal:** awaken three tide shrines at low tide by piling 100 kg of stones on each plate.
- **Night (20:00 to 04:30):** a storm. Get under a roof and keep tidelings off the lighthouse. Wood in the firebox repairs it.
- **Deliveries:** carry parcels gently from the post hut to earn rope.
- **Saving:** automatic every 30 seconds, when you pause, at dawn, when a shrine wakes and when you quit. "Save progress" on the pause screen saves right away. Progress stays on the device and browser you played on.
- **Tremors:** the giant stirs and gravity tilts for a few seconds.

| Key | Action |
|---|---|
| WASD, Shift, Space | Move, run, jump / swim up |
| E | Pick up / put down |
| Left mouse | Hold and release to throw; with empty hands, shove and chop |
| R / T | Turn held object / stand it on end |
| F / X | Lash held object / cut a lashing |
| Esc | Pause, graphics quality, sensitivity, volume |

Developer checks: `godot --headless --fixed-fps 60 --path . -- --check` (also `--save-a` then `--save-b`, `--menus`, `--shots day night`, `--perf`).

Every push to `main` runs the gameplay checks, then builds and publishes the web version.

| | |
|---|---|
| ![Storm](docs/storm.png) | ![Phone controls](docs/phone.png) |
