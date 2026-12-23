# Differences from the hybrid: auth, settings, paywall

- Register sends a Turnstile token, which the server requires. The security-check widget appears above the button only when Cloudflare wants the user to act; until the check passes, the button shows "Please complete the security check and try again."
- An expired or delinquent account sees the paywall only when it has no payment processor. Apple and Stripe subscribers stay on Home, because the paywall cannot fix their payment.
- A purchase that fails shows an alert. The hybrid only logs it.
- A second tap on a button that is still working is ignored.
- Settings shows this app's own version number.
- After a rejected token the login form starts empty. The hybrid can still show the last email.
