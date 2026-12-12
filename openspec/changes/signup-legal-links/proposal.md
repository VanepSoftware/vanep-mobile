# Sign-up: read the terms before accepting (VAN-103)

## Why

Both sign-up forms ask the user to accept the terms of use with a bare
checkbox. There is no way to read the text before accepting it.

## What changes

- One shared consent sentence with two links, "Terms of Use" and "Privacy
  Policy", on the account sign-up (client, driver and Google) and on the
  assistant sign-up. The terms state that signing up accepts both documents.
- The links open the official pages in an in-app browser:
  `https://www.vanep.com.br/termos` and
  `https://www.vanep.com.br/privacidade`. The website stays the only source of
  the text.
- Tapping a link does not change the checkbox; tapping the rest of the
  sentence still does.
- An error message is shown when the page cannot be opened.

## Out of scope

- Requiring the user to open the documents before accepting.
- Copying the legal text into the app.
- The web sign-up forms served by the API.
- No new dependency and no API change.
