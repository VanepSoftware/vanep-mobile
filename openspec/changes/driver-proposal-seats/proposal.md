# Driver proposals: van seats and keep current (VAN-116)

## Why

The quote request, composer and negotiation screens left out seats and the
"keep current" action. The API already exposes the occupancy
(`GET /api/drivers/me/occupancy`), now also per van (`vehicleToken`).

## What changes

- Quote request: occupancy, vacancies and projected occupancy per requested
  shift. With several vans, one block per van.
- The projection discounts the requested students who are already in the van
  in that shift, matched by dependent token in the driver's students list.
  Without that list only the current seats are shown.
- Composer: vacancies per requested shift under the chosen van; changing the
  van changes the vacancies.
- Adjustment screen: "Keep current" (opens the chat), "New version" and
  "End negotiation" (declines the request, with its own confirmation).

## Out of scope

- Vanep commission and net amounts (rule not defined).
- Reservation fee deducted from the first installment (rule not defined).
- "Keep current" recording the decision (needs an API route).
- Seats by the proposal start date: the occupancy is today's.