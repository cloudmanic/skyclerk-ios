# Rebuild notes

The goal is parity with the hybrid app in `../skyclerk-mobile`. Every intentional difference is listed here, one line each. Add yours to the section it belongs to.

## App and session
- Version is 4.0.0, because the App Store needs a number above the hybrid's 3.0.5.
- People updating from the hybrid sign in once more; its web storage is not read.
- The token is in the Keychain instead of web storage.
- Status bar text is light on dark pages. The hybrid leaves it dark, which is unreadable.
- A login that cannot load the user's accounts fails with a message instead of leaving the app half signed in.
- Always-location and microphone permission texts are gone; neither is used.
- After a rejected token the login form starts empty. The hybrid can still show the last email.
- A second tap on a button that is still working is ignored, so nothing is sent twice.
- The keyboard has a Done button on the entry, Labels and Upload Receipt screens, because the number pad cannot be closed without it.

## Messages
- Every server error shows its text. The hybrid shows a blank alert for some.
- Connection problems get their own message.
- A receipt upload that fails says so.

## Register
- The Cloudflare security check is added; the server refuses registrations without it. Its widget appears above the button only when Cloudflare wants the user to act.

## Home
- A reload always starts at page one and replaces the rows, so none appear twice.
- "Load More..." is hidden when the list is empty.
- Search text is encoded, so "&" and "+" work.
- Switching account empties the lists first, so one account's rows never show under another's name.
- Uploads still running stay in the Snap!Clerk list through a reload.
- Amounts of -$1,000 or more stay on one line and shrink to fit; the hybrid breaks them onto a second line, which makes the row taller.
- Add Income and Add Expense also work while the Settings tab shows; in the hybrid they do nothing there.
- The refresh strip follows iOS's own pull resistance, and pulling works only from the top of the list. While the finger is still down the list stays joined to its header; the hybrid opens a gap between them.
- Saving or deleting an entry also clears the text in the search field; the hybrid clears the search but leaves its text behind.
- Receipt pictures are kept in memory, because their links expire after five minutes.

## Add income or expense
- The date is the day on the phone's calendar. The hybrid uses UTC, which can be a day off.
- A typed minus sign is ignored; the screen decides between income and expense.
- Cancel on the Labels screen really cancels.
- Amounts accept the decimal key of the phone's region.
- Photos are sent as upright JPEG; the server rejects HEIC.
- "Select" without a choice does nothing; the hybrid throws an error behind the scenes.
- The upload error is shown in the app's own alert, titled "Oops!", instead of the web view's.
- Errors when loading or creating labels are shown, including the one for an empty name.

## Ledger entry
- The map is Apple's instead of Google's, with Apple's marker and controls; it covers the same area as Google's zoom 14.
- Three attachments are shown at the 50-point size; the hybrid shows none.
- A long note keeps its "Note" caption and wraps beside it; the hybrid pushes the caption out.
- The row's data from the ledger list is shown while the entry loads, instead of an empty card.
- An entry that cannot be loaded says so.
- File links older than four minutes are renewed before opening, because the server's links last five.

## Upload Receipt
- Submitting without a photo asks for one; the hybrid sends nothing and says nothing.
- "Select" in Categories without a choice keeps the field as it is.
- The Labels alert ticks exactly the chosen labels; the hybrid also ticks labels whose name is part of another's.
- A photo that cannot be read says so.

## Settings
- The version shown is this app's own.

## Subscription
- StoreKit 2 replaces the receipt-validation service, so no receipt or user name goes to a third party.
- A purchase is finished only after the server knows about it, and is reported again on the next launch if that failed.
- An expired or delinquent account sees the paywall only when it has no payment processor. Apple and Stripe subscribers stay on Home, because the paywall cannot fix their payment.
- A purchase that fails shows an alert. The hybrid only logs it.

## Known and open
- Upload Receipt is white, as in the hybrid; its stylesheet asks for a gray pattern with a rule browsers reject.
- `PurchaseService.restore()` exists, but no button calls it, as in the hybrid. Apple's review usually asks for one.
- The privacy manifest covers UserDefaults only. Mixpanel's data use still has to be declared in App Store Connect.
