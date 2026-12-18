# Spec Delta

## Purpose

Lets a supervisor find an item and see what is left of each size and colour.

## ADDED Requirements

### Requirement: Restock list and product list
The home screen SHALL list variants that are empty or low at the booth, and the stock screen all products with their pictures and totals, searchable by name.

#### Scenario: Nothing to restock
- **WHEN** no variant has 5 or fewer at the booth
- **THEN** the home screen says so

### Requirement: Sizes as a list
Product detail SHALL show one row per size with booth and warehouse quantity, for one colour at a time, with that colour's photo.

#### Scenario: Seven sizes
- **WHEN** a product has XS to 3XL
- **THEN** seven rows are listed in that order

### Requirement: Scan or type
The app SHALL open a variant from its QR label or a typed SKU, with its colour chosen and its size marked.

#### Scenario: Unknown code
- **WHEN** the code matches no item of this tenant
- **THEN** a message says so and scanning continues

#### Scenario: Camera not allowed
- **WHEN** camera permission is refused
- **THEN** typing the SKU is offered

### Requirement: No stale numbers
Stock SHALL be shown with the time it was loaded, refreshable by the user. When loading fails, the app MUST say so and offer to retry.

#### Scenario: Offline
- **WHEN** a product is opened without network
- **THEN** an error with retry is shown, not zeros
