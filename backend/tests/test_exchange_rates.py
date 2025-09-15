from datetime import datetime, timedelta, UTC

from fastapi.testclient import TestClient
from src.main import app
from src.routers.expenses import refresh_ecb_rates, round_to_significant_digits
from src.dependencies import get_cache

from .utils import RedisMock


redis_mock = RedisMock()
refresh_ecb_rates(redis_mock)


def get_cache_mock():
    return redis_mock


client = TestClient(app)
app.dependency_overrides[get_cache] = get_cache_mock


def test_round_to_significant_digits_1():
    v = 1894.1564
    r = round_to_significant_digits(v)
    assert r == 1894.16


def test_round_to_significant_digits_2():
    v = 0.00001045454564
    r = round_to_significant_digits(v)
    assert r == 0.0000104545


def test_refresh_ecb_rates():
    rm = RedisMock()
    assert not rm.exists("ecb_rates")
    before = datetime.now(UTC)
    refresh_ecb_rates(rm)
    assert rm.exists("ecb_rates")
    ts = rm.hget("ecb_rates", "timestamp")
    ts = datetime.fromisoformat(ts)
    assert before < ts < datetime.now(UTC)
    assert rm.hexists("ecb_rates", "data_date")
    assert rm.hexists("ecb_rates", "USD")
    assert rm.hexists("ecb_rates", "GBP")
    assert rm.hlen("ecb_rates") == 32


def test_bad_currency():
    response = client.get("/exr/euro/USD")
    assert response.status_code == 400
    response = client.get("/exr/EUR/dollars")
    assert response.status_code == 400


def test_get_EUR_USD():
    response = client.get("/exr/EUR/USD")
    assert response.status_code == 200
    d = response.json()
    assert "source" in d
    assert d["source"] == "ECB"
    assert "rate" in d
    assert d["rate"] == redis_mock.hget("ecb_rates", "USD")


def test_get_USD_EUR():
    response = client.get("/exr/USD/EUR")
    assert response.status_code == 200
    d = response.json()
    assert d["rate"] == round_to_significant_digits(
        1 / redis_mock.hget("ecb_rates", "USD")
    )


def test_get_USD_GBP():
    response = client.get("/exr/USD/GBP")
    assert response.status_code == 200
    d = response.json()
    assert d["rate"] == round_to_significant_digits(
        redis_mock.hget("ecb_rates", "GBP") / redis_mock.hget("ecb_rates", "USD")
    )


def test_get_JPY_BGN():
    response = client.get("/exr/JPY/BGN")
    assert response.status_code == 200
    d = response.json()
    assert d["rate"] == round_to_significant_digits(
        redis_mock.hget("ecb_rates", "BGN") / redis_mock.hget("ecb_rates", "JPY")
    )


def test_absent():
    response = client.get("/exr/EUR/ARS")
    assert response.status_code == 200
    d = response.json()
    assert d["rate"] is None
    assert d["source"] is None


def test_update_cache():
    old_ts = datetime.now(UTC) - timedelta(hours=25)
    old_ts = old_ts.isoformat()
    redis_mock.hset("ecb_rates", "timestamp", old_ts)
    assert redis_mock.hget("ecb_rates", "timestamp") == old_ts
    before = datetime.now(UTC)
    client.get("/exr/EUR/USD")
    ts = redis_mock.hget("ecb_rates", "timestamp")
    ts = datetime.fromisoformat(ts)
    assert ts != old_ts
    assert before < ts < datetime.now(UTC)


def test_notupdate_cache():
    old_ts = datetime.now(UTC) - timedelta(hours=23)
    old_ts = old_ts.isoformat()
    redis_mock.hset("ecb_rates", "timestamp", old_ts)
    assert redis_mock.hget("ecb_rates", "timestamp") == old_ts
    client.get("/exr/EUR/USD")
    assert redis_mock.hget("ecb_rates", "timestamp") == old_ts


def test_fill_cache():
    cache = RedisMock()
    assert not cache.exists("ecb_rates")
    app.dependency_overrides[get_cache] = lambda: cache
    before = datetime.now(UTC)
    response = client.get("/exr/EUR/ARS")
    assert response.status_code == 200
    d = response.json()
    assert d["rate"] is None
    assert d["source"] is None
    assert cache.exists("ecb_rates")
    assert cache.hlen("ecb_rates") == 32
    ts = cache.hget("ecb_rates", "timestamp")
    ts = datetime.fromisoformat(ts)
    assert before < ts < datetime.now(UTC)
