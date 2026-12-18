# AGENTS

Flutter app (Android, iOS) for MMMart tenant supervisors: scan a QR label, see booth and warehouse stock per
size and colour, submit count differences. Backend, API contract and OpenSpec changes live in `../mmmart`.

This file is for the **main (planning) agent**: it routes work to the subagents in `.claude/agents/` and verifies
their output. Layer rules live in the agent files and `.claude/conventions/`.

## Hard rules — every tool call, main agent and subagents

1. **`rtk` prefixes every shell command**, in each segment of a chain (`rtk flutter analyze && rtk flutter test`).
   If `command -v rtk` fails, stop and ask the user; never fall back to plain commands.
2. **`codegraph_explore` before `grep`/`Read` for any code question.** `grep`/`Read` confirm a line afterwards,
   or read non-code files. If the MCP server is not connected, stop and ask the user.
3. **Every subagent brief repeats rules 1–2** and names the tool `mcp__codegraph__codegraph_explore`.

## Operating model

| Agent | Owns |
|---|---|
| `logic-builder` | Entities, DTOs, repositories, controllers, Signals, network, token storage, DI |
| `ui-builder` | Pages, widgets, theme, router (`.claude/conventions/design_system.md`) |
| `test-writer` | Tests in `test/` |

- A feature runs `logic-builder`, then `ui-builder` (given the controller's API), then `test-writer`.
- Default model **haiku**, at most **3 at once**, parallel only for disjoint files.
- The app has no feature to copy yet: build the **first** one with model **sonnet**, review it closely, then name
  its files in the agent files as the reference.
- A brief starts cold: give the module, the files, the reference, the change's design and spec, and the commands
  to run. Read the diff and run the checks yourself before marking a task done.

## Work is planned in OpenSpec

Read `openspec/changes/add-app-foundation/` before writing code. `/opsx:propose` only writes artifacts; code starts
on a later `/opsx:apply`. Manual tasks stay `[ ]` for the user. Work beyond the tasks or design is raised first.

The API is defined in `../mmmart/openspec/changes/add-stock-scanning/design.md` (later `../mmmart/docs/mobile-api.md`).
Do not invent endpoints or fields, and do not edit `../mmmart` from here.

## Architecture (target, set by `add-app-foundation`)

```
lib/
├── main.dart
├── app/       router, di, theme
├── shared/    network, storage, result, failure, ui_state, widgets
└── modules/{auth,stock,scan}/
        entities/  repositories/ (+dtos/)  controllers/  views/{pages,widgets}/
```

View → Controller → Repository → Entity; dependencies point inward only. Stack: `signals`, `get_it`, `dio`,
`go_router`, `flutter_secure_storage`, `mobile_scanner`.

`add-app-foundation` built this structure (sign-in, stock home/list/detail, scan). Reference feature to copy: the `stock`
module (`lib/modules/stock/`). Controllers get `Result`-returning repositories; each repository has a fake for tests.
The app needs the API address at build time: `flutter run --dart-define=API_URL=http://<host>:<port>` (release builds accept HTTPS only).

## Commands

`flutter pub get`, `flutter analyze`, `flutter test`, `dart format .`, `flutter run`.
`make hot-reload` in a second terminal reloads the running app when a file in `lib/` changes (needs `entr`).
The code imports `package:material_ui/material_ui.dart`; `flutter analyze` is clean.

## Rules

- Text shown to users is Bahasa Indonesia; code is English.
- A supervisor sees only their own tenant. Sales are shown as quantities, never rupiah.
- A count difference changes stock only after an admin approves it on the web.
- Do not commit or push unless asked.

## Design

Reference: `design/mmmart-app.figcraft` (previews in `design/preview/`). Tokens are in `lib/app/theme.dart`. Inter is
not bundled yet (platform font is used).

- Calm and readable: large numbers, sizes as a list (one row per size), a picture for each product,
  red only for the logo and alerts.
- Glass is a light accent. Use `BackdropFilter` only on small fixed surfaces such as the bottom navigation,
  inside one `BackdropGroup` with `BackdropFilter.grouped`. Cards and list rows are translucent white without blur.
- Never put a `BackdropFilter` inside a scrolling list item.
- Show solid surfaces when `MediaQuery.highContrastOf` is true.
