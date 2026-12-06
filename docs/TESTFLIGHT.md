# TestFlight and the App Store

Team ID: H543HM5M5K. Bundle ID: com.lohver.meowtown (widget: com.lohver.meowtown.widgets).
iCloud container: iCloud.com.lohver.meowtown. App group: group.com.lohver.meowtown.

Signing is automatic. The TestFlight workflow (`.github/workflows/testflight.yml`) archives a Release build on a
GitHub Mac, signs it with an App Store Connect API key and uploads it. Run it from the Actions tab, or push to the
`testflight` branch. Each run uses build number 100 + the run number, so builds always go up.

## One-time setup (Alvin)

1. API key. App Store Connect, Users and Access, Integrations, App Store Connect API, Team Keys. Request access
   if asked, then Generate API Key: name "GitHub", access Admin (needed to create signing certificates and profiles).
   Download the .p8 file (Apple lets you download it once). Note the Key ID and the Issuer ID shown above the list.
2. GitHub secrets. github.com/lohver/Meowtown, Settings, Secrets and variables, Actions, New repository secret:
   - `ASC_KEY_ID`: the Key ID
   - `ASC_ISSUER_ID`: the Issuer ID
   - `ASC_KEY_P8`: open the .p8 file in a text editor and paste all of it, including the BEGIN and END lines
3. First run. Claude starts the workflow. It registers the bundle IDs, app group, iCloud container and push on the
   team, then the upload step stops because there's no app record yet. That's expected.
4. App record. App Store Connect, Apps, +, New App: iOS, name Meowtown (if taken, try "Meowtown: walk with cats"),
   primary language English, bundle ID com.lohver.meowtown, SKU meowtown. Then Claude runs the workflow again.
5. Testers. When the build shows in TestFlight (about 15 minutes after upload), add yourself to an internal testing
   group. For a second phone with another Apple ID, add that person in Users and Access first (any role), then to the
   group. Internal testers need no Beta App Review. Install the TestFlight app on both phones.

## CloudKit for TestFlight

TestFlight and App Store builds use CloudKit's production environment, which only has record types once they're
deployed from development. Do this once, at icloud.developer.apple.com, container iCloud.com.lohver.meowtown:

1. Development, Schema, Record Types, +:
   - `Profile` with a field `data`, type Bytes
   - `Mail` with a field `data`, type Bytes
   - `GameEvent` with a field `json`, type String
2. Development, Schema, Indexes: add `recordName` as Queryable on GameEvent (the app lists all events).
3. GameEvent security roles: World can read; leave create to the team only, so players can't add events.
4. Deploy Schema Changes, then Deploy to Production.

The same schema is in `cloudkit/schema.ckdb` for `xcrun cktool import-schema` if a management token is set up later.

If the iCloud container isn't listed after the first run, create it in Certificates, Identifiers and Profiles,
Identifiers, iCloud Containers, then run the workflow again.

## Universal links

`site/.well-known/apple-app-site-association` tells iOS that meowtown.app/join belongs to the app, so an invite
opens Meowtown straight away when it's installed. Without the app, the page forwards to the iCloud link as before.
