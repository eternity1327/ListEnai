from fastapi import FastAPI
from fastapi.responses import HTMLResponse

from app import database
from app.privacy import PRIVACY
from app.routers import sessions

database.init()

app = FastAPI(title="ListenAI")
app.include_router(sessions.router)


@app.get("/privacy", response_class=HTMLResponse)
def privacy():
    return PRIVACY


@app.get("/health")
def health():
    return {"status": "running"}
