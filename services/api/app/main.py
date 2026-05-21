import os

from fastapi import FastAPI


app = FastAPI(title="SourceHub API")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}


@app.get("/api/info")
def info() -> dict[str, str]:
    return {
        "name": os.getenv("SOURCEHUB_NAME", "SourceHub"),
        "stage": os.getenv("SOURCEHUB_STAGE", "phase1-skeleton"),
        "version": os.getenv("SOURCEHUB_VERSION", "0.1.0"),
    }
