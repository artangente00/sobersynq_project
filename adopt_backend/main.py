# backend/main.py
# SoberSynq — Adopt a Friend Backend
# FastAPI + Petfinder API → Google Cloud Run
#
# Deploys to: https://sobersynq-adopt-XXXX.run.app

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from contextlib import asynccontextmanager
import uvicorn

from config import settings
from services.petfinder_service import PetfinderService
from routes import animals


@asynccontextmanager
async def lifespan(app: FastAPI):
    # Startup: authenticate with Petfinder
    await PetfinderService.instance().authenticate()
    yield
    # Shutdown cleanup if needed


app = FastAPI(
    title="SoberSynq Adopt API",
    description="Pet adoption feature powered by Petfinder — Palm Springs Animal Shelter",
    version="1.0.0",
    lifespan=lifespan,
)

# CORS — allow Flutter app and web demo
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Restrict to your domains in production
    allow_credentials=True,
    allow_methods=["GET"],
    allow_headers=["*"],
)

# Routes
app.include_router(animals.router, prefix="/animals", tags=["Animals"])


@app.get("/health")
async def health():
    return {
        "status": "ok",
        "service": "sobersynq-adopt",
        "shelter": settings.shelter_name,
        "shelter_id": settings.shelter_id,
    }


if __name__ == "__main__":
    uvicorn.run("main:app", host="0.0.0.0", port=8080, reload=True)
