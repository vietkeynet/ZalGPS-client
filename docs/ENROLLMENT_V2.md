# CTRL-01 Android enrollment review

This is a wire contract for review with the private Server V2 team. The installed
client still uses the legacy enrollment service. No route is enabled by this code.

| Behavior | Legacy client | V2 proposal |
| --- | --- | --- |
| POST path | `/v1/enroll` | `/v2/client/enroll` |
| Request | Code, installation ID, model and optional existing device ID | Code, installation ID, explicit consent and mode |
| Device selection | Local ID supplied when linking | Operator binds the code to the intended device. Client checks the returned link ID against the existing local ID. |
| Success | Name, device ID and approved ingest URL | Same installation ID, device ID, control credential and integer configuration schema 1 |
| Lost reply | Existing service behavior | Close attempt. Require operator-assisted recovery. Never replay the code automatically. |

## Before connecting the app

The server must authenticate the operator, enforce tenant and device scope, rate
limit requests and consume each activation atomically. The app must verify the
trusted HTTPS origin, prohibit redirects and fallback, bound response time and
size, and validate JSON without duplicate fields. The value validator accepts
decoded objects and cannot detect duplicate keys in raw JSON.

Require user consent and current administrator authorization before sending.
Invalidate the attempt on explicit Stop, withdrawal, timeout or identity changes.
Recheck these conditions inside the existing single-writer configuration lock
before committing. Store the credential in protected installation storage and
verify durable readback before acknowledging success. Never print the request or
grant. Do not copy the credential into GPS settings or reuse it for ingestion.

The control contract does not issue the GPS ingest credential or authorize
changing the server URL, rewriting history or starting tracking. Those require
separate acceptance. Do not replace the legacy endpoint with a redirect.

## Reproduction

With the locked Dart package configuration available, run
`dart tool/check_enrollment_v2.dart`. The optional `--synthetic-json` flag emits
only deterministic fixtures. Compare both requests and the result with Server
`v2/contracts/client-control/v1/openapi.json` at revision `5eee70763`.
