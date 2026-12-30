# Juno GPS — native iOS starter project

A native SwiftUI / MapKit iOS application foundation. It includes a live user-location map, map selection, place search, decimal coordinate entry, local saved places, route waypoint storage and in-app route preview, an assistant integration seam, and StoreKit 2 subscription plumbing.

## Important scope and iOS limitation

**The app does not spoof or override system-wide location.** An ordinary iOS app using public APIs cannot replace the location delivered by Core Location to other apps. The preview marker and route playback in this project update Juno's own selected coordinate only. They do not alter the device GPS, other apps, or Apple's location services.

Xcode's location simulation is a developer/testing facility associated with a debug run and developer tooling. It is not a public API an App Store app can invoke to globally change another app's location. There is no "restore GPS" operation needed here because this app never changes system location.

## Requirements

- macOS with a current Xcode release
- iOS 17.0+ deployment target
- An Apple Developer account for device signing and App Store distribution
- Network access for MapKit place search and map tiles

## Open and run

1. Open `JunoGPS.xcodeproj` in Xcode.
2. Select the `JunoGPS` target and set your own Team and a unique Bundle Identifier.
3. Connect an iPhone or choose an iOS Simulator.
4. Build and run.
5. On a device, grant **While Using the App** location permission to test live GPS.

The project has not been built with Xcode in this environment. A macOS/Xcode build and physical-device verification remain required.

## App icon

The supplied black-and-white ghost artwork is included in `Assets.xcassets/AppIcon.appiconset` as the app icon source. Verify the generated icon appearance in Xcode before release.

## StoreKit

The StoreKit 2 manager expects `com.juno.gps.pro.monthly`. Create a matching auto-renewable subscription in App Store Connect, configure pricing and subscription group, then use a StoreKit Configuration file for local sandbox testing. No purchase success is simulated. The identifier and commercial terms must be verified before release.

## AI backend

`AssistantService` accepts an optional HTTPS endpoint and sends a JSON body containing `message`. The endpoint must be an authenticated backend you operate and should return `{ "reply": "..." }`. Put provider credentials on that server, not in this project. Configure authentication, abuse prevention, privacy disclosures, retention limits, and rate limits before enabling a remote model. The shipped endpoint is `nil`, so the assistant clearly identifies that remote AI is not configured.

## Current implementation status

- MapKit map, current-location annotation, map tapping: implemented
- Location permission and live Core Location updates: implemented
- Place search using MKLocalSearch: implemented
- Decimal coordinate editor and range validation: implemented
- Copy selected coordinates: implemented
- Local saved places with SwiftData: implemented
- Local route waypoint saving and simple in-app waypoint preview: implemented
- StoreKit 2 product loading, purchase, restore and entitlement observation: implemented; App Store Connect configuration required
- AI service boundary: implemented; secure backend and authentication required
- System-wide location spoofing: **not supported by public iOS app APIs**
- Drive/flight road routing, joystick, scheduled background routines, paired-device integrations, account system, export/import, full location history and remote AI: not implemented in this starter
- Automated UI/device tests and App Store submission: not performed

## Privacy

The app requests foreground location only. Saved places and routes are stored locally using SwiftData. There is no account service or remote location-history upload in this project.


## Required Discord login

The app now gates its main tabs behind Discord OAuth sign-in using the Authorization Code flow with PKCE (`S256`). It requests only the `identify` scope, fetches the signed-in user's basic profile, stores OAuth tokens in iOS Keychain, attempts session restoration, and provides sign-out/revocation.

### One-time setup

1. Create a Discord application in the Discord Developer Portal.
2. Copy its **Application ID** (not the client secret).
3. Open `JunoGPS/Services/DiscordAuthService.swift` and replace `YOUR_DISCORD_APPLICATION_CLIENT_ID`.
4. In the Discord application's OAuth2 redirect settings, register this exact redirect URI: `junogps://oauth/discord`.
5. Keep the URL scheme `junogps` registered in `Info.plist` (already added).
6. Build and test the sign-in flow on an iPhone or iOS Simulator.

The iOS client uses PKCE and does not contain a Discord client secret. Do not add a bot token or client secret to the app. If you later add server-side features, authenticate the app's requests to your own backend and validate the Discord identity there rather than trusting a user ID sent by the client.

### What Discord login does — and does not do

Discord login establishes which Discord account is signed in and can be used to associate Juno settings or an account record. It does **not** grant GPS spoofing powers, change iOS location services, bypass app permissions, or make other apps receive a simulated location. The current GPS preview remains inside Juno only.
