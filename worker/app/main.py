from fastapi import FastAPI

app = FastAPI(title="sejong-campus-worker")


@app.get("/health")
def health() -> dict[str, str]:
    return {"status": "ok"}
