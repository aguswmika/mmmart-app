# Spec Delta

## Purpose

Controls who uses the supervisor app and for how long.

## ADDED Requirements

### Requirement: Sign in and stay signed in
The app SHALL sign a supervisor in with email and password, keep the session across restarts and renew it without asking while the server allows.

#### Scenario: Wrong password
- **WHEN** the server refuses the sign-in
- **THEN** its message is shown and the email stays filled in

#### Scenario: Session ended
- **WHEN** the session can no longer be renewed
- **THEN** the sign-in screen is shown

### Requirement: Sign out clears the device
Signing out SHALL remove the stored tokens and loaded data, even when the server cannot be reached.

#### Scenario: No network
- **WHEN** the user signs out offline
- **THEN** the sign-in screen is shown and reopening the app does not restore the session
