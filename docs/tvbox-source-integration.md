# TVBox Source Integration Plan

## Goal

Design how SourceHub should integrate TVBox source management without reimplementing an entire ecosystem that already exists elsewhere.

The current recommendation is to treat an existing project such as AList-TvBox as an optional external service managed by SourceHub, not as embedded code inside SourceHub.

## Scope In This Document

- Research the public deployment and management model of AList-TvBox
- Evaluate whether it fits SourceHub as an independent service
- Define a Docker Compose based integration pattern
- Preserve a fallback plan if AList-TvBox is not a good fit

## Research Summary

### Candidate A: AList-TvBox

Repository:

- https://github.com/power721/alist-tvbox

Observed public positioning:

- The repository describes itself as an "AList proxy server for TvBox, support playlist and search."
- The GitHub repository page shows a latest release `1.2.1` dated `May 5, 2026`.

Public deployment information found in the upstream README:

- Direct Java run is documented
- Docker run is documented
- Docker Hub image usage is documented
- Example image names shown by upstream include:
  - `haroldli/alist-tvbox`
  - `haroldli/xiaoya-tvbox:latest`

Public runtime endpoints found in upstream docs:

- Management UI: `http://your-ip:4567/`
- TVBox subscription output:
  - `GET /sub/{id}`
  - `GET /sub/{token}/{id}`
- Multi-repo output:
  - `GET /repo/{id}`
  - `GET /repo/{token}/{id}`
- TvBox/VOD endpoints:
  - `GET /vod`
  - `GET /vod/{token}`
  - `GET /vod1`
  - `GET /vod1/{token}`
- Playlist endpoints:
  - `GET /m3u8`
  - `GET /m3u8/{token}`

Public management capabilities confirmed from upstream docs:

- Add subscription sources
  - Upstream docs say a subscription can contain multiple URLs separated by commas.
- Disable sources
  - Upstream docs describe `blacklist` and `sites-whitelist` in subscription customization.
- Rename sources
  - Upstream docs show overriding a source `name` by matching its `key`.
- Add custom sources
  - Upstream docs show adding new objects under `sites` and `parses`.
- Site management APIs exist
  - `GET /api/sites`
  - `POST /api/sites`
  - `POST /api/sites/{id}`
  - `DELETE /api/sites/{id}`
- Subscription management APIs exist
  - `GET /api/subscriptions`
  - `POST /api/subscriptions`
  - `DELETE /api/subscriptions/{id}`

Sorting assessment:

- Upstream public docs clearly show drag-to-reorder behavior for some UI sections such as BiliBili configuration.
- I did not find equally explicit public documentation proving a generic "sort all TVBox source subscriptions" API or a stable source ordering contract for SourceHub to rely on.
- Conclusion: add, disable, rename, and custom append are documented; generic source ordering support is not documented clearly enough yet and should be treated as "needs live verification" before SourceHub depends on it.

Configuration and persistence observations:

- Upstream docs show persistent data under `/data` or `/etc/xiaoya`.
- Default management credentials are documented as `admin / admin`.
- The docs mention first-start loaded files and persistent database behavior, which implies stateful local storage rather than stateless config-only startup.
- The docs describe backup and restore of an embedded H2 database.

License assessment:

- The repository page did not expose a visible `LICENSE` file in the root file listing during this review.
- The GitHub repository API returned `"license": null` during this review.
- Because licensing is not clearly established from the public repo page, SourceHub should not copy upstream code into its own repository.
- Safe posture for now: run it only as an external service, or treat it as a reference for protocol behavior.

### Candidate B: Minimal SourceHub Generator

This is not a third-party project. It is the fallback architecture if AList-TvBox is rejected.

Definition:

- SourceHub generates a minimal TVBox subscription JSON from forms/templates.
- SourceHub does not attempt to replicate AList-TvBox media search, storage integration, scraping, WebDAV, device sync, or playback proxying.

What it would support:

- Maintain source URL lists
- Prefix/rename source names
- Blacklist/whitelist selected sources
- Emit a static or API-served subscription JSON

What it would intentionally not support in phase 1:

- AList/OpenList storage integration
- Search proxying
- Device pairing
- Share import pipelines
- Rich runtime admin UI parity with AList-TvBox

## Fit Assessment

### Why AList-TvBox Is Attractive

- Already provides subscription output endpoints used by TVBox clients
- Already has a management UI and REST APIs
- Already has Docker deployment guidance
- Already supports source customization concepts SourceHub needs early:
  - multi-URL subscriptions
  - blacklist/whitelist
  - source name override
  - custom source append

### Why AList-TvBox Is Not a Perfect Drop-In

- It is much broader than "source management"
  - It includes storage integration, playback proxying, device sync, share import, WebDAV, search, and other media-facing capabilities
- It is stateful and keeps its own database and local files
- Generic source ordering support is not sufficiently documented for SourceHub to rely on without runtime testing
- License visibility is unclear from the public repository page
- Default credentials in docs mean SourceHub must enforce safer wrapper deployment defaults if enabled

## Recommended Integration Pattern

### Positioning

SourceHub should act as the control plane and service orchestrator.

It should not absorb AList-TvBox code. It should manage:

- whether the service is enabled
- where it is reachable
- whether it is healthy
- which subscription entry URL should be shown to users

### Docker Compose Design

Add AList-TvBox as an optional independent service in `docker-compose.yml`, behind a Compose profile or separate override file.

Recommended shape:

```yaml
services:
  tvbox-source:
    image: haroldli/alist-tvbox:latest
    container_name: sourcehub-tvbox-source
    restart: unless-stopped
    ports:
      - "${TVBOX_SOURCE_PORT:-14567}:4567"
    volumes:
      - ./data/tvbox-source:/data
    healthcheck:
      test: ["CMD", "wget", "-qO-", "http://127.0.0.1:4567/"]
      interval: 15s
      timeout: 5s
      retries: 5
      start_period: 20s
    profiles:
      - tvbox-source
```

Notes:

- Keep it optional with a Compose profile to avoid forcing all SourceHub deployments to run it.
- Persist its runtime data under SourceHub-managed `data/tvbox-source/`.
- Do not expose its state files in Git.
- If later testing shows upstream uses another preferred volume path for all features, align to upstream rather than inventing an internal layout.

### SourceHub API Responsibilities

SourceHub API should not proxy or mutate AList-TvBox internals in phase 1.

It should only provide:

- service discovery
  - whether `tvbox-source` is configured/enabled
  - container health
  - configured public base URL
- safe metadata endpoints
  - management UI URL
  - subscription example URL
  - last health check result
- future placeholder for managed integration
  - optional subscription address proxying decision later

Suggested internal endpoint additions in a later SourceHub phase:

- `GET /api/integrations/tvbox-source`
- `GET /api/integrations/tvbox-source/health`

Example response:

```json
{
  "enabled": true,
  "service": "sourcehub-tvbox-source",
  "status": "healthy",
  "uiUrl": "http://localhost:14567/",
  "subscriptionExample": "http://localhost:14567/sub/0",
  "mode": "external-service"
}
```

### SourceHub Web Responsibilities

SourceHub Web should surface AList-TvBox as a managed external module.

Phase 1 UI expectations:

- Show module card: `TVBox Source Management`
- Show status:
  - not configured
  - starting
  - healthy
  - unhealthy
- Show links:
  - open management UI
  - copy subscription example URL
- Show integration mode text:
  - `Managed external service`

Do not iframe or skin the AList-TvBox admin UI in SourceHub for now.

Reason:

- It creates auth, CSP, session, and upgrade-coupling problems immediately
- It turns SourceHub into a fragile wrapper instead of a stable orchestrator

## Future Decision: Proxy Subscription URL Or Not

This should stay deferred.

### Option 1: Direct Upstream URL

Example:

- `http://sourcehub-host:14567/sub/0`

Pros:

- Simplest
- Matches upstream behavior
- No SourceHub request transformation risk

Cons:

- Users see the integration service port directly
- Future migration to another backend changes the exposed URL

### Option 2: SourceHub Proxy URL

Example:

- `http://sourcehub-host:18080/api/tvbox/subscriptions/default`

Pros:

- Stable public contract owned by SourceHub
- Easier backend replacement later

Cons:

- More responsibility for auth, caching, and error handling
- Higher chance of subtle incompatibility with TVBox clients

Recommendation:

- Phase 1: direct upstream URL
- Phase 2 decision point: proxy only if SourceHub must standardize multiple backends

## Fallback Plan If AList-TvBox Is Not Suitable

Use a minimal generator mode inside SourceHub.

### Trigger Conditions

Choose fallback if one or more of these become blockers:

- unclear or unacceptable license status
- unstable or undocumented management API behavior
- too much unrelated functionality and operational risk
- unacceptable security posture for default deployment
- unacceptable upgrade complexity

### Fallback Output

SourceHub would generate only:

- aggregated source subscription JSON
- optional static assets referenced by that JSON
- simple blacklist/rename overlays

### Fallback Benefit

This keeps SourceHub aligned with its role as a unified admin plane without recreating AList-TvBox's full media runtime.

## Recommended Decision

Short-term recommendation:

- Keep AList-TvBox as the primary external-service integration candidate
- Do not vendor or copy its source into SourceHub
- Do not promise full CRUD parity in SourceHub UI yet
- Add only orchestration, health visibility, and outbound links first
- Preserve a generator-only fallback if licensing or management semantics remain unclear

## Suggested Next Validation Step

Before implementing the actual Compose integration, run a disposable evaluation instance and verify:

1. Real container startup path and persistent volume path
2. Whether `GET /` is a reliable health probe or a better unauthenticated endpoint exists
3. Whether login is required for the management APIs SourceHub may eventually call
4. Whether source ordering is truly supported and persisted
5. Whether subscription IDs are stable enough for SourceHub to link directly
6. Whether default credentials can be overridden cleanly at first boot

## Sources

- AList-TvBox repository: https://github.com/power721/alist-tvbox
- AList-TvBox API document: https://github.com/power721/alist-tvbox/blob/master/api.md
- AList-TvBox Chinese usage document: https://github.com/power721/alist-tvbox/blob/master/doc/README_zh.md
- Docker Hub listing referenced by upstream: https://hub.docker.com/r/haroldli/alist-tvbox
