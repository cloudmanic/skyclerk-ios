# Rebuild notes

The goal is parity with the hybrid app in `../skyclerk-mobile`. Every intentional difference is listed here, one line each. Add yours to the section it belongs to.

## App and session
- Version is 4.0.0, because the App Store needs a number above the hybrid's 3.0.5.
- People updating from the hybrid sign in once more; its web storage is not read.
- The token is in the Keychain instead of web storage.
- Status bar text is light on dark pages. The hybrid leaves it dark, which is unreadable.
- A login that cannot load the user's accounts fails with a message instead of leaving the app half signed in.
- Always-location and microphone permission texts are gone; neither is used.

## Messages
- Every server error shows its text. The hybrid shows a blank alert for some.
- Connection problems get their own message.
- A receipt upload that fails says so.

## Register
- The Cloudflare security check is added; the server refuses registrations without it.

## Home
- A reload always starts at page one and replaces the rows, so none appear twice.
- "Load More..." is hidden when the list is empty.
- Search text is encoded, so "&" and "+" work.
- Switching account empties the lists first, so one account's rows never show under another's name.
- Uploads still running stay in the Snap!Clerk list through a reload.

## Add income or expense
- The date is the day on the phone's calendar. The hybrid uses UTC, which can be a day off.
- A typed minus sign is ignored; the screen decides between income and expense.
- Cancel on the Labels screen really cancels.
- Amounts accept the decimal key of the phone's region.
- Photos are sent as upright JPEG; the server rejects HEIC.

## Ledger entry
- The map is Apple's instead of Google's.

## Subscription
- StoreKit 2 replaces the receipt-validation service, so no receipt or user name goes to a third party.
- A purchase is finished only after the server knows about it, and is reported again on the next launch if that failed.

## Known and open
- Upload Receipt is white, as in the hybrid; its stylesheet asks for a gray pattern with a rule browsers reject.
- `PurchaseService.restore()` exists, but no button calls it, as in the hybrid. Apple's review usually asks for one.
- The server can call an account expired even if it pays through another service. The paywall then has no way out, as in the hybrid.
- The privacy manifest covers UserDefaults only. Mixpanel's data use still has to be declared in App Store Connect.
