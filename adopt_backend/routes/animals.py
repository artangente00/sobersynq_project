# backend/routes/animals.py

from fastapi import APIRouter, HTTPException, Query
from typing import Optional
from services.petfinder_service import PetfinderService

router = APIRouter()


def normalize_animal(raw: dict) -> dict:
    """Normalize Petfinder animal to clean app format."""
    photos = [
        p.get("large") or p.get("medium") or p.get("small", "")
        for p in raw.get("photos", [])
        if p.get("large") or p.get("medium") or p.get("small")
    ]

    attrs = raw.get("attributes", {})
    tags = raw.get("tags", [])

    breeds = raw.get("breeds", {})
    breed_str = breeds.get("primary", "Mixed")
    if breeds.get("secondary"):
        breed_str += f" / {breeds['secondary']}"
    if breeds.get("mixed"):
        breed_str += " Mix"

    return {
        "id": str(raw.get("id", "")),
        "name": raw.get("name", "Unknown"),
        "species": raw.get("species", "Unknown"),
        "breeds": {"primary": breed_str},
        "gender": raw.get("gender", "Unknown"),
        "age": raw.get("age", "Unknown"),
        "size": raw.get("size", "Unknown"),
        "colors": raw.get("colors", {}),
        "description": (raw.get("description") or "").strip() or "No description available.",
        "photos": photos,
        "tags": tags,
        "status": raw.get("status", "adoptable"),
        "url": raw.get("url", ""),
        "attributes": {
            "spayed_neutered": attrs.get("spayed_neutered", False),
            "house_trained": attrs.get("house_trained", False),
            "declawed": attrs.get("declawed", False),
            "special_needs": attrs.get("special_needs", False),
            "shots_current": attrs.get("shots_current", False),
        },
        "environment": raw.get("environment", {}),
        "contact": raw.get("contact", {}),
        "organization_id": raw.get("organization_id", ""),
        "published_at": raw.get("published_at", ""),
    }


@router.get("")
async def list_animals(
    type: Optional[str] = Query(None, description="Dog or Cat"),
    gender: Optional[str] = Query(None, description="Male or Female"),
    age: Optional[str] = Query(None, description="Baby, Young, Adult, Senior"),
    size: Optional[str] = Query(None, description="Small, Medium, Large, Extra Large"),
    breed: Optional[str] = Query(None),
    name: Optional[str] = Query(None),
    page: int = Query(1, ge=1),
    limit: int = Query(20, ge=1, le=100),
):
    """
    List adoptable animals from Palm Springs Animal Shelter.
    Filters: type, gender, age, size, breed, name
    """
    try:
        data = await PetfinderService.instance().get_animals(
            species=type,
            gender=gender,
            age=age,
            size=size,
            breed=breed,
            name=name,
            page=page,
            limit=limit,
        )
        animals = [normalize_animal(a) for a in data.get("animals", [])]
        pagination = data.get("pagination", {})

        return {
            "animals": animals,
            "pagination": {
                "count": pagination.get("count", len(animals)),
                "page": pagination.get("current_page", page),
                "total_pages": pagination.get("total_pages", 1),
                "total_count": pagination.get("total_count", len(animals)),
            },
            "shelter": "Palm Springs Animal Shelter",
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/types")
async def get_types():
    """Get available animal types and breeds for filter dropdowns."""
    try:
        types_data = await PetfinderService.instance().get_animal_types()
        dog_breeds_data = await PetfinderService.instance().get_breeds("Dog")
        cat_breeds_data = await PetfinderService.instance().get_breeds("Cat")

        return {
            "types": [t["name"] for t in types_data.get("types", [])],
            "dog_breeds": [b["name"] for b in dog_breeds_data.get("breeds", [])],
            "cat_breeds": [b["name"] for b in cat_breeds_data.get("breeds", [])],
            "ages": ["Baby", "Young", "Adult", "Senior"],
            "sizes": ["Small", "Medium", "Large", "Extra Large"],
            "genders": ["Male", "Female"],
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))


@router.get("/{animal_id}")
async def get_animal(animal_id: str):
    """Get a single animal's full details."""
    try:
        data = await PetfinderService.instance().get_animal(animal_id)
        animal = data.get("animal")
        if not animal:
            raise HTTPException(status_code=404, detail="Animal not found")
        return normalize_animal(animal)
    except HTTPException:
        raise
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))
