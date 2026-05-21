# SourceHub Architecture

Phase 1 uses a two-service layout:

- `sourcehub-api`: FastAPI application for health and metadata endpoints
- `sourcehub-web`: Nginx static frontend that proxies API requests to the API container

This keeps the initial deployment lightweight while preserving a clean path for future service expansion.
