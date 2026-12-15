# Monasebty API

Run the Fastify gateway and three HTTP services with Node.js 20.12+ and npm. From the repository root, run

```sh
cd backend
npm ci
npm run dev
```

The default gateway is at `http://localhost:8080`. Check `GET /health` for process liveness and `GET /ready` for connectivity to all three services. To use compiled JavaScript, run `npm run build` then `npm start`. Use `npm test` for integration tests with temporary data and ephemeral ports.

## Service boundaries

| SERVICE | Default port | Responsibilities |
| --- | --- | --- |
| gateway | 8080 | Public API, CORS, Helmet, rate limiting, planner and quote aggregation |
| catalog | 8081 | Venue search, calendars, venue assignments and vendor categories |
| planner | 8082 | Planner defaults, checklist, budget, guests, saved venues |
| quotes | 8083 | Quote validation, delivery and private inboxes |

Each domain has a model for data and business logic, a controller for HTTP routes and a view for JSON presentation. Planner and quotes check venue references over the catalog HTTP API. The gateway only forwards requests to explicitly registered routes. Internal routes omit the public `/api/v1` prefix.

By default `SERVICE=all` starts all four listeners in one process. Internal data routes require a service key generated in memory. To run the services independently, generate a secret once with `openssl rand -hex 32`, set the same `INTERNAL_API_KEY` in every process (at least 32 characters), build once and run each command in a separate terminal from `backend/`.

```sh
SERVICE=catalog npm start
SERVICE=planner npm start
SERVICE=quotes npm start
SERVICE=gateway npm start
```

Copy `.env.example` to `.env` to override defaults. Existing environment variables take precedence. Set `HOST` and `PORT` for the gateway. Internal listeners use `INTERNAL_HOST` (loopback by default) and the corresponding `*_PORT`. For separate machines set `CATALOG_URL`, `PLANNER_URL` and `QUOTES_URL` to their reachable HTTP origins. Keep internal ports private. Use a comma-separated list of exact browser origins in `CORS_ORIGINS`. An empty list permits all origins for development.

## JSON data

Paths are relative to `DATA_DIR` (default `./data`). Copy both sample JSON files to a custom directory before using it.

- Edit `catalog.json` to change the `cities` list, default `city`, venues, prices, capacities, photo names and vendor categories. Each venue has a `city` matching an entry in `cities`. Each category accepts optional `listings` with `name` and `description` strings. Use unique IDs with letters, digits, underscores or hyphens. Photo names refer to bundled Flutter PNGs without extensions.
- Edit `defaults.json` to set the saved venues, budget and groups for new planners. The starting date defaults to today in Casablanca. Set `date` if you want a specific future wedding date. Keep at least one task. Checklist labels, order and membership apply to existing plans too. Keep task IDs stable to preserve progress. The optional task with ID `date` is marked complete when the user sets a date.
- The services validate these files on each request. Flutter refreshes its snapshot on launch. Run `npm run offline` to regenerate the bundled first-launch sample from the two tracked JSON files before rebuilding Flutter.
- The services create `planners/<uuid>.json` and `quotes/<uuid>.json` on demand. Keep user data outside version control. The default runtime folders are ignored. Each write uses a temporary file and atomic rename. Malformed documents are preserved and requests fail until the data is repaired.

Use one writer process per domain and data directory. This temporary file store assumes a local filesystem and small datasets. There is no automatic import of previous PostgreSQL data. Keep a backup of any previous database if you need those records.

## Local demo

Run `npm run demo` from this directory. See the [four-account walkthrough](../README.md#try-the-local-demo). Only this mode enables simulated checkout. The isolated `.demo/` directory contains a private `logins.json` and its own data. The first startup seeds the catalog, and later restarts keep listing changes. Stop the server and move that directory to a private backup location if you want a fresh demo.

## Connecting a vendor

1. In the regular environment, create your own customer account. Read its UUID from the authenticated `GET /api/v1/profile` response and set `SUPER_ADMIN_ID` to that UUID in the gateway environment. Restart the gateway. Leaving it unset disables administrative access. Public registration and profile edits cannot grant roles.
2. Add the venue to `data/catalog.json` with a unique, stable ID. The vendor selects **Profile → Create account → Register as a vendor** and supplies a business name and phone.
3. Open **Profile → Vendor verification** as the owner. Contact the applicant and independently verify their authority. Approve and assign an available venue or reject the application. Revocation removes all of that vendor’s assignments. The gateway checks current access on each protected request.
4. The approved vendor opens **Profile → Vendor inbox** to publish and withdraw dates. Customers choose a published date and use **Send quote request**. The vendor can read the request and reply using the supplied email. Delivery is in-app only.
5. In the demo a signed-in customer can also simulate a purchase. The catalog checks the current price and date, serializes purchases against calendar changes and blocks reuse of a sold date. Receipts appear only for the buyer and the original vendor while assigned.

Keep `accounts/`, `calendars/`, `planners/`, `quotes/` and `access.json` private. The catalog stores assignments, rejected applications and test orders in `access.json`. For existing installations it reads the legacy `vendors.json` until the first access update. Calendars are scoped by vendor and venue. The inbox displays only requests addressed to that account for venues it still manages.

## Updating cities

Download the [HCP 2024 census workbook](https://www.hcp.ma/file/242341/). Run `python3 scripts/cities.py /path/to/workbook.xlsx` from this directory, then `npm run offline` and `dart format ../Monassebty-flutter/lib/city_names.dart`. The importer keeps commune and urban center names, merges repeat names within a province, and distinguishes same-named places in different provinces. Review changes to IDs before updating any saved profiles.

## Public API

All application paths below use `/api/v1`. Register with `name`, `email`, `password` (10–128 characters), `city` (catalog spelling) and `language` (`en`, `fr` or `ar`). Vendor applications also require `accountType: "vendor"`, `business` and `phone`. Login requires email and password. Both return `token` and `profile`. Send `Authorization: Bearer <token>` for all private routes. The public gateway ignores incoming installation IDs. Earlier installation files are retained without providing anonymous access.

Passwords use salted scrypt. Sessions expire after seven days, with up to eight active sessions per account. Logout revokes the presented session. Use HTTPS outside local development and keep internal service ports private.

| Method and path | Purpose |
| --- | --- |
| `POST /auth/register`, `POST /auth/login`, `POST /auth/logout` | Register, sign in or end a session. |
| `GET /profile`, `PUT /profile` | Read the profile or replace name, city and language. |
| `GET /admin/vendors`, `PUT /admin/vendors` | Owner only. Submit applicant `id`, `decision` (`approve` or `reject`) and `venue` when approving. |
| `GET /orders`, `POST /orders` | Read authorized orders. Demo customers post `venue`, `date`, `expectedPrice` in MAD and a unique UUID `requestId` reused on retry. |
| `GET /vendor` | Load assigned venues and received requests. |
| `PUT /vendor/availability` | Submit `venue`, `date` and boolean `available`. |
| `GET /catalog` | Return cities, venues, published dates, categories and the Casablanca clock. |
| `GET /clock` | Return `serverTime`, `localDate` and `timeZone` independently of the data services. |
| `GET /planner-template` | Return the current starting checklist, budget, guest groups and wedding date for new guest plans. Requires no account. |
| `GET /venues` | Search by `city`, `date`, `query`, `capacity=any\|small\|medium\|large`, `minPrice` and `maxPrice`. |
| `GET /venues/:id` | Fetch a venue. |
| `GET /vendor-categories` | List categories by name. |
| `GET /planner` | Initialize or load the plan with `checklist` metadata and quote `requests`. |
| `PUT /planner` | Replace date, saved IDs, tasks, budget and groups. Quotes are independent. |
| `GET /quote-requests` | List the planner's requests, most recent first. |
| `POST /quote-requests` | Check capacity and availability and deliver to the linked vendor. Returns 201. |

Read the current `revision` from the planner before updating it. A stale revision returns 409. Use calendar dates from today through the end of the twentieth following year in Africa/Casablanca.

Example planner update for the supplied checklist

```json
{
  "revision": 0,
  "date": "2027-05-17",
  "saved": ["riad"],
  "tasks": [true, false, false, false],
  "taskIds": ["date", "venue", "guests", "photographer"],
  "budget": { "Venue": 30000, "Catering": 35000 },
  "groups": { "Family": 80, "Friends": 50 }
}
```

Use IDs from `checklist` alongside the completion flags. Older clients can omit `taskIds` and submit flags in current checklist order. Refresh the planner if the task set changes.

For a quote, use a published date and one UUID per submission. Reuse the same UUID and content on retry.

```json
{
  "requestId": "aa9c166d-45d6-4e68-b9d7-31161a38ce82",
  "venue": "riad",
  "date": "2027-05-17",
  "guests": 120,
  "email": "couple@example.com",
  "message": "Please include dinner."
}
```
