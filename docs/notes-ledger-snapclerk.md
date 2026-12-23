# Notes: ledger entry, add screens, labels, upload receipt

Intentional differences from the hybrid, one line each.

## Ledger entry
- Three attachments are shown at the 50-point size; the hybrid shows none.
- A long note keeps its "Note" caption and wraps beside it; the hybrid pushes the caption out.
- The row's data from the ledger list is shown while the entry loads, instead of an empty card.
- An entry that cannot be loaded says so.
- File links older than four minutes are renewed before opening, because the server's links last five.
- The map has Apple's marker and controls; it covers the same area as Google's zoom 14.

## Add income or expense
- A second tap on the submit button while saving is ignored, so an entry is not added twice.
- "Select" without a choice does nothing; the hybrid throws an error behind the scenes.
- The upload error is shown in the app's own alert, titled "Oops!", instead of the web view's.
- The keyboard has a Done button on every screen with text fields, like the web view's, because the number pad cannot be closed without it.

## Labels
- Errors when loading or creating labels are shown, including the one for an empty name.
- A second tap on the add button while a label is being created is ignored.

## Upload Receipt
- Submitting without a photo asks for one; the hybrid sends nothing and says nothing.
- "Select" in Categories without a choice keeps the field as it is.
- The Labels alert ticks exactly the chosen labels; the hybrid also ticks labels whose name is part of another's.
- A photo that cannot be read says so.
