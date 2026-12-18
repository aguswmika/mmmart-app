# Spec Delta

## Purpose

Keeps the app recognisably MMMart and readable in a busy venue.

## ADDED Requirements

### Requirement: Readable first
Text SHALL meet a contrast of 4.5 to 1, follow the phone's text size, and status MUST be written, not only coloured: "Habis" for 0 at the booth, "Menipis" for 1 to 5.

#### Scenario: Large text
- **WHEN** the phone uses a large font size
- **THEN** quantities and labels stay fully visible

### Requirement: Glass is an accent
Blur SHALL be used only on the bottom navigation, and surfaces MUST be solid in high contrast mode.

#### Scenario: High contrast
- **WHEN** high contrast is on
- **THEN** no surface is translucent
