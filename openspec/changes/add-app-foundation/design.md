# Design

## Context

`lib/` holds `main.dart` and `app/theme.dart` with placeholder colours. Flutter 3.50 reports `package:flutter/material.dart` as deprecated (information only). The sister app `../centrow-app` uses layers View → Controller → Repository → Entity with `signals`, `get_it`, `dio`, `go_router`.

## Goals / Non-Goals

**Goals:** fast to open an item from a scan; same structure as `centrow-app` so it is familiar.

**Non-Goals:** offline cache, a generic UI kit, tablet layout, moving off `material.dart` now.

## Decisions

### Same stack and layers as `centrow-app`
`lib/app` (router, injection, theme), `lib/shared` (network, storage, widgets), `lib/modules/{auth,stock,scan}`. Plus `flutter_secure_storage` for tokens and `mobile_scanner` for the camera. Versions are taken when the packages are added.

### Repository interface with a fake
Each module's repository is an interface; a fake serves tests and lets screens be built before the API exists.

### Token renewal in one Dio interceptor
On 401 it refreshes once, queues parallel requests, and signs out if refresh fails. Photo requests use the same client so they carry the token.

### Base URL at build time
`--dart-define=API_URL=...`. Release builds accept only HTTPS; cleartext is allowed in debug for a local server.

### Glass
One `BackdropGroup`; `BackdropFilter.grouped` on the navigation bar only. Cards are white at about 82% without blur. A spike showed this renders close to the design; it was not measured on a phone.

## Risks / Trade-offs

- [Blur cost on cheap phones] → measured in the manual task; drop the blur if frames drop.
- [API not ready] → build on the fake, then verify against the real server.
