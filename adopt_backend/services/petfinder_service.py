# backend/services/petfinder_service.py
# Handles Petfinder API v2 authentication and requests
# Petfinder uses OAuth2 client_credentials flow
# Tokens expire after 3600 seconds — auto-refreshed

import httpx
import time
from typing import Optional
from config import settings


class PetfinderService:
    _instance: Optional["PetfinderService"] = None

    def __init__(self):
        self._token: Optional[str] = None
        self._token_expiry: float = 0
        self._client = httpx.AsyncClient(timeout=15.0)

    @classmethod
    def instance(cls) -> "PetfinderService":
        if cls._instance is None:
            cls._instance = cls()
        return cls._instance

    async def authenticate(self):
        """Get OAuth2 access token from Petfinder."""
        response = await self._client.post(
            f"{settings.petfinder_api_base}/oauth2/token",
            data={
                "grant_type": "client_credentials",
                "client_id": settings.petfinder_client_id,
                "client_secret": settings.petfinder_client_secret,
            },
        )
        response.raise_for_status()
        data = response.json()
        self._token = data["access_token"]
        self._token_expiry = time.time() + data.get("expires_in", 3600) - 60
        print(f"✅ Petfinder authenticated. Token valid until: {self._token_expiry}")

    async def _ensure_token(self):
        if not self._token or time.time() >= self._token_expiry:
            await self.authenticate()

    def _headers(self) -> dict:
        return {"Authorization": f"Bearer {self._token}"}

    async def get_animals(
        self,
        species: Optional[str] = None,
        gender: Optional[str] = None,
        age: Optional[str] = None,
        size: Optional[str] = None,
        breed: Optional[str] = None,
        name: Optional[str] = None,
        page: int = 1,
        limit: int = 20,
    ) -> dict:
        """Fetch animals available for adoption at the configured shelter."""
        await self._ensure_token()

        params = {
            "organization": settings.shelter_id,
            "status": "adoptable",
            "page": page,
            "limit": min(limit, 100),
        }

        if species:
            params["type"] = species
        if gender:
            params["gender"] = gender.lower()
        if age:
            params["age"] = age.lower()
        if size:
            params["size"] = size.lower().replace(" ", "-")
        if breed:
            params["breed"] = breed
        if name:
            params["name"] = name

        response = await self._client.get(
            f"{settings.petfinder_api_base}/animals",
            params=params,
            headers=self._headers(),
        )
        response.raise_for_status()
        return response.json()

    async def get_animal(self, animal_id: str) -> dict:
        """Fetch a single animal by ID."""
        await self._ensure_token()

        response = await self._client.get(
            f"{settings.petfinder_api_base}/animals/{animal_id}",
            headers=self._headers(),
        )
        response.raise_for_status()
        return response.json()

    async def get_animal_types(self) -> dict:
        """Fetch available animal types (Dog, Cat, etc.)."""
        await self._ensure_token()

        response = await self._client.get(
            f"{settings.petfinder_api_base}/types",
            headers=self._headers(),
        )
        response.raise_for_status()
        return response.json()

    async def get_breeds(self, animal_type: str) -> dict:
        """Fetch breeds for a given animal type."""
        await self._ensure_token()

        response = await self._client.get(
            f"{settings.petfinder_api_base}/types/{animal_type}/breeds",
            headers=self._headers(),
        )
        response.raise_for_status()
        return response.json()
