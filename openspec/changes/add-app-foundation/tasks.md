# Tasks

## 1. Base

- [x] 1.1 Add the packages and the `lib/app`, `lib/shared`, `lib/modules` structure; verify `flutter analyze` and `flutter test`
- [x] 1.2 Replace the theme with the approved tokens and add `GlassSurface`, `StatusTag`, `SizeList`, `ProductPhoto` with the MMMart logo asset; verify widget tests for seven sizes, large text and high contrast

## 2. Sign-in

- [x] 2.1 Add the API client with response envelope, token storage and refresh interceptor; verify unit tests for one refresh with parallel requests and for refresh failure
- [x] 2.2 Add sign-in, sign-out and the guarded router; verify widget tests for the scenarios of `app-sign-in`

## 3. Stock and scan

- [x] 3.1 Add the stock entities, repository (real and fake), home and product list; verify controller and widget tests, including the offline error
- [x] 3.2 Add product detail with colour tabs and size list; verify widget tests
- [x] 3.3 Add scan and SKU entry with camera permission for Android and iOS; verify tests for unknown code and refused permission

## 4. Verification

- [x] 4.1 Update `README.md` (API_URL) and `AGENTS.md`; run `flutter analyze` and `flutter test`
- [ ] 4.2 (manual) On a low-end Android phone against the real server: sign in, scan printed labels, check scrolling stays smooth
