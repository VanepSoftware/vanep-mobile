# Remove the rating of the client (VAN-179)

## Why

Clients are not rated in Vanep. The app never had a screen for a driver to rate
them, and the API no longer sends the rating (vanep-api-java #463).

## What changes

- The client summary has no rating, so the account menu of a client never shows
  the star.
- While the summary loads, the menu of a client no longer reserves the line
  under the e-mail, which would always disappear.

The rating of the driver stays as it is. The app works with the API before and
after #463: a `rating` that still comes for a client is ignored.
