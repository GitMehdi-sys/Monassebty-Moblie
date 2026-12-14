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
| catalog | 8081 | Venue search, venue details, vendor categories |
| planner | 8082 | Planner defaults, checklist, budget, guests, saved venues |
| quotes | 8083 | Quote validation and history |

Each domain has a model for data and business logic, a controller for HTTP routes and a view for JSON presentation. Planner and quotes check venue references over the catalog HTTP API. The gateway only forwards requests to explicitly registered routes. Internal routes omit the public `/api/v1` prefix.

By default `SERVICE=all` starts all four listeners in one process. To run them independently, build once and run each command in a separate terminal from `backend/`.

```sh
SERVICE=catalog npm start
SERVICE=planner npm start
SERVICE=quotes npm start
SERVICE=gateway npm start
```

Copy `.env.example` to `.env` to override defaults. Existing environment variables take precedence. Set `HOST` and `PORT` for the gateway. Internal listeners use `INTERNAL_HOST` (loopback by default) and the corresponding `*_PORT`. For separate machines set `CATALOG_URL`, `PLANNER_URL` and `QUOTES_URL` to their reachable HTTP origins. Keep internal ports private. Use a comma-separated list of exact browser origins in `CORS_ORIGINS`. An empty list permits all origins for development.

## JSON data

Paths are relative to `DATA_DIR` (default `./data`). Copy both sample JSON files to a custom directory before using it.

- Edit `catalog.json` to change location, venues, prices, capacities, photo names and vendor categories. Each category accepts optional `listings` with `name` and `description` strings. Use unique IDs with letters, digits, underscores or hyphens. Photo names refer to bundled Flutter PNGs without extensions.
- Edit `defaults.json` to change the starting date, saved venues, budget and groups for new planners. Keep at least one task. Checklist labels, order and membership apply to existing plans too. Keep task IDs stable to preserve progress. The optional task with ID `date` is marked complete when the user sets a date.
- The services validate these files on each request. Flutter refreshes its snapshot on launch. Run `npm run offline` to regenerate the bundled first-launch sample from the two tracked JSON files before rebuilding Flutter.
- The services create `planners/<uuid>.json` and `quotes/<uuid>.json` on demand. Keep user data outside version control. The default runtime folders are ignored. Each write uses a temporary file and atomic rename. Malformed documents are preserved and requests fail until the data is repaired.

Use one writer process per domain and data directory. This temporary file store assumes a local filesystem and small datasets. There is no automatic import of previous PostgreSQL data. Keep a backup of any previous database if you need those records.

## Public API

All application paths below use `/api/v1`. Send an installation UUID as `X-Planner-Id` for planner and quote calls. The ID provides no authentication. Anyone who knows it can read and change the plan. Quote requests contain personal data and do not contact vendors. Use test data only.

| Method and path | Purpose |
| --- | --- |
| `GET /catalog` | Return city, country, venues and categories with vendor listings. |
| `GET /venues` | Search by `query`, `capacity=any\|small\|medium\|large`, `minPrice` and `maxPrice`. |
| `GET /venues/:id` | Fetch a venue. |
| `GET /vendor-categories` | List categories by name. |
| `GET /planner` | Initialize or load the plan with `checklist` metadata and quote `requests`. |
| `PUT /planner` | Replace date, saved IDs, tasks, budget and groups. Quotes are independent. |
| `GET /quote-requests` | List the planner's requests, most recent first. |
| `POST /quote-requests` | Record a request after checking capacity. Returns 201. |

Example planner update for the supplied checklist

```json
{
  "date": "2027-05-17",
  "saved": ["riad"],
  "tasks": [true, false, false, false],
  "taskIds": ["date", "venue", "guests", "photographer"],
  "budget": { "Venue": 30000, "Catering": 35000 },
  "groups": { "Family": 80, "Friends": 50 }
}
```

Use IDs from `checklist` alongside the completion flags. Older clients can omit `taskIds` and submit flags in current checklist order. Refresh the planner if the task set changes.

Example quote submission

```json
{
  "venue": "riad",
  "date": "2027-05-17",
  "guests": 120,
  "email": "couple@example.com",
  "message": "Please include dinner."
}
```
