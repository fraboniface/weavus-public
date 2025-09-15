from pydantic_settings import BaseSettings


SUPPORTED_LANGUAGES = ["en", "fr"]
DEFAULT_LANGUAGE = "en"


class Settings(BaseSettings):
    """
    Class to handle environment variables.
    During tests, no environment variable is set, so testing=True.
    When True, that flag disables all functionalities linked to integration with external services.
    During tests, all variables will be set to their default value defined here.
    Make sure to explicitely set an env var TESTING=False in any other context.
    """

    testing: bool = True

    database_url: str = "postgresql://soda:my_pwd@localhost:5432/soda_dev"
    sqlalchemy_echo: bool = False
    redis_host: str | None = None
    redis_port: int = 6379

    authjwt_secret_key: str = (
        "testvalue"  # run openssl rand -hex 32 to generate a new secret key
    )
    algorithm: str = "HS256"
    access_token_expires_days: int = 1
    access_token_expires_minutes: int = 0
    fcm_token_validity_days: int = 30

    s3_credentials: str = "testvalue"
    boto3_max_delete_objects: int = 1000
    google_application_credentials: str = "testvalue"

    otp_service: str = "octopush"
    octopush: str = "testvalue"
    twilio: str = "testvalue"

    sms_otp_activated: bool = False  # flag to disable SMS OTP


settings = Settings()
