from redis import Redis
from .config import settings

cache = None
if not settings.testing:
    if settings.redis_host:
        cache = Redis(
            host=settings.redis_host,
            port=settings.redis_port,
            decode_responses=True,
        )
