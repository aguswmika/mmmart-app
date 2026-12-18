# MMMart app design system

Sources: `design/preview/*.png` and `design/mmmart-app.figcraft`; behaviour in `add-app-foundation` specs
(`app-appearance`, `app-stock`). Tokens live in `lib/app/theme.dart`; widgets use them, never literals.
`theme.dart` still holds placeholder colours until task 1.2 replaces them with these, shared with the web
(`../mmmart/web/app/main.css`).

## Colour

| Token | Value | Use |
|---|---|---|
| page | `#EEEEF0` | background, with soft salmon and blue-grey blurs |
| ink | `#1C1C1E` | text |
| muted | `#58585E` | secondary text |
| control | `#2A2A2D` | primary buttons, selected tab |
| line | `#E2E2E6` | dividers |
| alert | `#B42318` | a zero quantity, errors, the logo |
| low / lowInk | `#FBEFCF` / `#754708` | "Menipis" |
| empty / emptyInk | `#FBE4E2` / `#8F1C13` | "Habis" |

## Look

- One font (Inter), large bold numbers, text contrast at least 4.5 to 1.
- Pill buttons, dark for the main action, full width. Rounded cards and bottom navigation.
- Red only for the logo and alerts. The logo (`design/assets/`) is never altered and sits on light surfaces.
- Screens show only what the current change covers, even when a preview shows more (such as "Terjual").

## Stock

- Sizes are a list, one row per size (XS to 3XL order), one colour at a time; the scanned size is marked.
- Booth quantity 0 is "Habis", 1 to 5 "Menipis", written out as well as coloured.
- A product picture wherever a product is listed, with a placeholder when there is none.

## Glass

- One `BackdropGroup`; `BackdropFilter.grouped` on the bottom navigation only, never in a scrolling list item.
- Cards and rows are white at about 82% without blur.
- `MediaQuery.highContrastOf` true: every surface is solid.

## Layout

- Phone, portrait. No tablet layout.
- Respect safe areas. Touch targets 48dp or more. Text follows the phone's text size without clipping.
- UI text is Bahasa Indonesia.
