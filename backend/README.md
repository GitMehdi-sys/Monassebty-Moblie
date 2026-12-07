# Monasebty API

TypeScript REST API for the Flutter wedding marketplace and planner. It uses Fastify, PostgreSQL, and Prisma. It persists the app's Casablanca venue catalog, planner date, saved venues, checklist, budget, guest groups, and quote requests. Vendor category metadata is available; actual vendor listings are empty in the current Flutter concept.

## Run locally

Requirements: Node.js 20+, npm, and Docker Compose.

```sh
cd backend
cp .env.example .env
docker compose up -d postgres
npm install
npm run db:generate
npm run db:migrate
npm run db:seed
npm run dev
```

The API listens on `http://localhost:8080`. `GET /health` checks process health. Database migrations are committed under `prisma/migrations`; use `npm run db:migrate` in deployed environments. Configure `DATABASE_URL`, `HOST`, `PORT`, and comma-separated `CORS_ORIGINS` in the deployment environment. Use a managed PostgreSQL database and a strong unique password outside local development.

## Flutter client

The client sets `X-Planner-Id` to a locally generated UUID on planner and quote routes. Its configured default URLs cover web and the Android emulator; pass `--dart-define=API_BASE_URL=https://host/api/v1` for other devices or deployment. Existing planner data loads from the API when reachable. Mutations sync to PostgreSQL, and shared preferences continue to provide offline storage.

Planner IDs are anonymous installation identifiers, not authentication. Anyone who obtains an ID can read or change that plan. Add real identity and authorization before using this API for private production accounts. Quote requests are recorded in the backend; this demo does not email vendors or establish venue availability. Quote request email addresses are personal data, so deploy with appropriate access controls, retention, and privacy terms.

## API

All JSON routes are under `/api/v1`.

| Method and path | Purpose |
| --- | --- |
| `GET /venues` | List sample venues; supports `query`, `capacity=any\|small\|medium\|large`, `minPrice`, and `maxPrice`. |
| `GET /venues/:id` | Venue details. |
| `GET /vendor-categories` | Catering, photography, and flower categories. |
| `GET /planner` | Load or initialize a plan. Requires `X-Planner-Id`. |
| `PUT /planner` | Replace planner date, saved venue IDs, checklist booleans, budget map, and guest group map. Requires `X-Planner-Id`. |
| `GET /quote-requests` | List that planner's quote requests. Requires `X-Planner-Id`. |
| `POST /quote-requests` | Record a quote request. Requires `X-Planner-Id`; body: `{ "venue": "riad", "date": "2027-05-17", "guests": 120, "email": "you@example.com", "message": "" }`. |
| `GET /health` | Process liveness. |

`PUT /planner` example:

```json
{
  "date": "2027-05-17",
  "saved": ["riad"],
  "tasks": [true, false, false, false],
  "budget": { "Venue": 30000, "Catering": 35000, "Photography": 10000 },
  "groups": { "Family": 80, "Friends": 50, "Other guests": 20 }
}
```

Inputs are validated, quote guest counts are checked against venue capacity, requests are rate-limited, and unexpected errors do not expose server details.
