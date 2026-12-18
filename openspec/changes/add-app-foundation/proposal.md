# Proposal

## Why

Tenant supervisors need to check sizes and colours left at the booth from their phone. The app is an empty skeleton.

## What Changes

- Sign-in and sign-out for tenant supervisors.
- Home with items to restock, product list, product detail with sizes as a list, per colour, with photos.
- Scan a QR label, or type a SKU, to open that item.
- The approved look from `design/mmmart-app.figcraft`.

Not in this change: physical count, history, sales figures (no server support yet), offline use, push notifications.

## Capabilities

### New Capabilities
- `app-sign-in`: access to the app and its session.
- `app-stock`: finding items by list or scan and reading their stock.
- `app-appearance`: look and readability.

### Modified Capabilities
None. The repository has no specs yet.

## Impact

- `lib/**`, `test/**`, `pubspec.yaml`, camera permission for Android and iOS.
- Depends on the API of `add-stock-scanning` in `../mmmart` (contract in its `design.md`, later `docs/mobile-api.md`). Screens can be built against a fake repository before the server is ready.
