# AGENTS.md

Guidance for coding agents working in **blueworks_v2**, a Roblox Luau game project synced via Rojo.

## Tech Stack & Tooling

- **Language:** Luau (Roblox runtime)
- **Toolchain (`aftman.toml`):**
  - `rojo@7.7.0` — project sync and place building (`default.project.json`)
  - `wally@0.3.2` — package management (`wally.toml`, `wally.lock`)
  - `selene@0.29.0` — static analysis / linting (`selene.toml`, `std = "roblox"`)
- **Core Packages (`wally.toml`):**
  - **Knit** (`sleitnick/knit@^1.7`) — server Services and client Controllers
  - **Red** (`red-blox/red@2.3.0`) + **Guard** (`red-blox/guard@1.0.1`) — typed client/server remotes
  - **ProfileStore** (`lm-loleris/profilestore@^1.0.0`) — player data persistence
  - **FastCastRedux** (`encodedvenom/fastcastredux@0.1.3`) — projectile ballistics
- **Vendored / Third-Party Modules (avoid editing directly):**
  - `src/ReplicatedStorage/Packages/` (Wally-managed)
  - `src/ReplicatedStorage/Modules/ShapecastHitbox/`
  - `src/ReplicatedStorage/Modules/SmartBone/`
  - `src/ServerScriptService/Libraries/ProfileStore/`

## Directory Structure

Rojo maps `src/` directly into the Roblox `DataModel` (`default.project.json`, `$ignoreUnknownInstances: true`):

```text
src/
├── ReplicatedFirst/
│   └── SmartBoneRuntime.client.lua
├── ReplicatedStorage/
│   ├── Modules/
│   │   ├── Data/                # Static config tables (DataTemplate, BulletInfo, MovementSettings, Tiers, Dialog, Documents)
│   │   ├── Environment/         # Shared environment modules (FastCastRedux wrapper)
│   │   ├── ShapecastHitbox/     # Vendored hitbox library
│   │   ├── SmartBone/           # Vendored bone physics library
│   │   └── Util/                # Shared utilities & Math/ helpers (GetPath, SetPath, PlaySound, Spring, SimplePath, etc.)
│   ├── Packages/                # Wally shared packages (Knit, Red, Guard, FastCastRedux, _Index)
│   └── Remotes/                 # Red.Event / Red.Function definitions validated with Guard
├── ServerScriptService/
│   ├── Server.server.lua        # Server entrypoint: initializes _G.Knit, _G.Signal, Red, ProximityPrompts
│   └── Libraries/
│       ├── Classes/
│       │   └── CharacterClass/  # Server character OOP model + sub-classes (Health, Gun, Inventory, Movement, EffectClass, etc.)
│       ├── ProfileStore/        # Vendored ProfileStore module
│       └── Services/            # Knit Services (CharacterService, DataService, CombatService, MapService/, NPCService/, InventoryService/, etc.)
├── StarterGui/
│   ├── SGUI.client.lua          # Client entrypoint: starts Knit, detects device, auto-loads Libraries modules
│   └── Libraries/
│       ├── Controllers/         # Knit Controllers (DataController, etc.)
│       ├── Environment/         # Client gameplay systems (Camerawork/, Guns/, LightEnv/, VFX/, Viewmodel, MeleeLocal)
│       ├── Gui/                 # HUD & screen UI modules (DeathGui/, EffectGui/, TimeUpGui/, InventoryGui, StartGui, etc.)
│       └── Misc/                # Helper modules (_mousetracking)
└── StarterPlayer/
    ├── StarterCharacterScripts/
    │   ├── Animate.client.lua
    │   ├── SCLocal.client.lua   # Character entrypoint: auto-loads Libraries/*.lua
    │   └── Libraries/           # Per-character client modules (MovementLocal, CharLeaning, Ragdolls/, etc.)
    └── StarterPlayerScripts/    # Mapped in Rojo (currently empty)
```

## Build, Dev, Lint & Test Commands

```bash
# Install toolchain versions from aftman.toml
aftman install

# Install/update Wally packages
wally install

# Build Roblox place file (gitignored)
rojo build -o "blueworks_v2.rbxlx"

# Live-sync src/ with Roblox Studio
rojo serve

# Lint Luau sources with Selene
selene src
```

- **Testing:** No automated unit test runner is configured for project code (`.spec.luau` files under `ReplicatedStorage/Modules/SmartBone/` belong to the vendored library). Verify gameplay changes via `rojo serve` in Roblox Studio.
- **Selene rules (`selene.toml`):** `unused_variable = "warn"`; `multiple_statements`, `parenthese_conditions`, `global_usage`, and `empty_if` are allowed.

## Architecture & Lifecycle

- **Server Bootstrap (`src/ServerScriptService/Server.server.lua`):**
  - Exposes `_G.Signal` (`sleitnick_signal`) and `_G.Knit`.
  - Requires `Red` and any remotes that must bind server-side at startup (`VMAnim`, `DamageCamSway`).
  - Loads all services under `ServerScriptService/Libraries/Services` via `_G.Knit.AddServices(...)`, starts Knit (`_G.Knit.Loaded = true`), and configures all Workspace `ProximityPrompt`s (`KeyCode.F`, `Custom` style).
- **Client Bootstrap (`src/StarterGui/SGUI.client.lua`):**
  - Exposes `_G.Signal` and `_G.Knit`, loads controllers from `StarterGui/Libraries/Controllers`, and starts Knit (`_G.Knit.Ready = true`).
  - Detects platform (`Console`, `Mobile`, `Desktop`) and fires `CharService.DeviceUpdate`.
  - Once `Player:GetAttribute("Device")` is set, auto-loads every top-level `ModuleScript` under `StarterGui/Libraries` (skipping `_template`, `_mousetracking`, child modules of other `ModuleScript`s, and `Controllers`) by calling `task.spawn(require(mod).Function)`.
- **Character Bootstrap (`src/StarterPlayer/StarterCharacterScripts/SCLocal.client.lua`):**
  - Waits for `Player:GetAttribute("Device")` and `_G.Knit`, then calls `require(mod).Function()` for each child `ModuleScript` in `StarterCharacterScripts/Libraries`.
- **Character OOP (`CharacterClass`):**
  - Instantiates composed sub-classes (`AmmoClass`, `EffectClass`, `GunClass`, `HealthClass`, `HitboxClass`, `InventoryClass`, `LeanClass`, `MovementClass`, `NodeClass`, `NoiseClass`, `NightVisionClass`, `SanityClass`, `ScoreClass`, `StaminaClass`, `TeamClass`), exposes each on `self[class.ClassName]`, drives stepped updates from a single `RunService.PreSimulation` connection, and cleans up via `:Destroy()` (`setmetatable(self, nil)`, `table.clear(self)`, `table.freeze(self)`).
- **Networking:**
  - Uses both Knit service `Client` methods/signals (`Knit.CreateSignal()`) and `Red` events/functions in `src/ReplicatedStorage/Remotes/` validated with `Guard`.
- **Player Data:**
  - `DataService` manages `ProfileStore` sessions using `ReplicatedStorage/Modules/Data/DataTemplate.lua` (store key appends `_Dev` in Studio) and syncs paths to `DataController` via `GetData` and `UpdateData` remotes (`GetPath` / `SetPath`).

## Coding Conventions

- **File Extensions:** Use `.lua` for project code (`*.server.lua`, `*.client.lua`, and `init.lua` for folder modules).
- **Section Layout:** Organize modules top-to-bottom with comment headers and column-aligned `=` assignments:
  - `-- Services`
  - `-- Modules and objects`
  - `-- Vars and consts`
  - `-- [[ funcs ]] --` (or `-- [[ SECTION NAME ]] --`)
- **Common Service Aliases:** `RepStorage` (`ReplicatedStorage`), `S3` (`ServerScriptService`), `SGUI` (`StarterGui`), `UIS` (`UserInputService`).
- **Luau Style:**
  - Use light Luau type annotations on parameters and returns (e.g., `function Service:Foo(player : Player) : ()`).
  - Prefer `task.spawn` / `task.wait`, string interpolation (`` `...` ``), and generalized iteration (`for _, v in tbl do`).
  - `_G.Knit` and `_G.Signal` are expected globals across server and client modules.
- **Auto-Loaded Client Modules:** Any new module placed under `StarterGui/Libraries/{Environment,Gui}` or `StarterPlayer/StarterCharacterScripts/Libraries` must return a table with a `.Function()` method unless it is nested inside a parent `ModuleScript` (folder module with `init.lua`).
- **Use Existing Templates:** Follow the in-repo templates when adding new modules:
  - Knit Service: `src/ServerScriptService/Libraries/Services/_templateService.lua`
  - Knit Controller: `src/StarterGui/Libraries/Controllers/_templateController.lua`
  - Character sub-class: `src/ServerScriptService/Libraries/Classes/CharacterClass/_templateClass.lua`
  - Status effect: `src/ServerScriptService/Libraries/Classes/CharacterClass/EffectClass/_templateEffect.lua`
  - NPC entity: `src/ServerScriptService/Libraries/Services/NPCService/Entities/_template.lua`
  - Inventory item: `src/ServerScriptService/Libraries/Services/InventoryService/Template.lua`
  - VFX module: `src/StarterGui/Libraries/Environment/VFX/_template.lua`
  - Character script library: `src/StarterPlayer/StarterCharacterScripts/Libraries/_template.lua`
