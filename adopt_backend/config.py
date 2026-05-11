# backend/config.py

from pydantic_settings import BaseSettings


class Settings(BaseSettings):
    # 🔧 DEVELOPER: Set these as environment variables or in .env file
    petfinder_client_id: str = "YOUR_PETFINDER_CLIENT_ID"
    petfinder_client_secret: str = "YOUR_PETFINDER_CLIENT_SECRET"

    # Palm Springs Animal Shelter — Petfinder organization ID
    # Find at: https://www.petfinder.com/animal-shelters-and-rescues/search/
    shelter_id: str = "CA1971"
    shelter_name: str = "Palm Springs Animal Shelter"

    # Petfinder API
    petfinder_api_base: str = "https://api.petfinder.com/v2"

    class Config:
        env_file = ".env"
        env_file_encoding = "utf-8"


settings = Settings()
