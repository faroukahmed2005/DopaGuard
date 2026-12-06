"""DopaGuard API — the server decides, the phone enforces (file 03).

Run:  .venv\\Scripts\\uvicorn app.main:app --host 0.0.0.0 --port 8000
Docs: http://localhost:8000/docs
"""
import logging
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from . import errors
from .config import API_PREFIX
from .db import Base, SessionLocal, engine
from .routers import devices, plan, sync, tasks
from .seed import seed_challenges

logging.basicConfig(level=logging.INFO)


@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(engine)
    with SessionLocal() as db:
        seed_challenges(db)
    yield


app = FastAPI(title="DopaGuard API", version="0.1.0", docs_url="/docs", lifespan=lifespan)
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])
errors.install(app)

for r in (plan.router, devices.router, sync.router, tasks.router):
    app.include_router(r, prefix=API_PREFIX)

