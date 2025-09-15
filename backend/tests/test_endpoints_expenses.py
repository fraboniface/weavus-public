from datetime import datetime

from fastapi.testclient import TestClient
from src import schemas, security
from src.crud.expenses import *
from src.main import app
from . import utils
from .utils import db

client = TestClient(app)


def test_post_expense_event_inexistent():
    data = {
        "event_id": 5,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [{"user_id": 1, "weight": 1}, {"user_id": 2, "weight": 1}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 404


def test_post_expense_no_access():
    data = {
        "event_id": 1,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [{"user_id": 1, "weight": 1}, {"user_id": 2, "weight": 1}],
    }
    token = security.create_access_token("789")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 403


def test_post_expense_no_beneficiaries():
    data = {
        "event_id": 1,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 422


def test_post_expense_bad_beneficiaries():
    data = {
        "event_id": 1,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [{"user_id": 1, "weight": 1}, {"user_id": 2, "weight": -1}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 422


def test_post_expense():
    data = {
        "event_id": 1,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [{"user_id": 1, "weight": 1}, {"user_id": 2, "weight": 1}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    res = schemas.Expense(**response.json())
    try:
        assert res.amount == data["amount"]
        assert res.title == data["title"]
        assert res.event_id == data["event_id"]
        assert res.currency == data["currency"]
        assert str(res.date) == data["date"]
        assert res.payer_id == data["payer_id"]
        benef_dicts = res.model_dump()["beneficiaries"]
        for d in benef_dicts:
            assert res.id == d.pop("expense_id")
        assert benef_dicts == [{**k, **{"amount": None}} for k in data["beneficiaries"]]
    finally:
        client.delete(
            "/expense",
            headers={"Authorization": f"Bearer {token}"},
            params={"expense_id": res.id},
        )


def test_put_expense():
    data = {
        "event_id": 1,
        "payer_id": 1,
        "title": "Test",
        "amount": 10,
        "currency": "EUR",
        "expense_type": "expense",
        "date": str(datetime.now()),
        "beneficiaries": [{"user_id": 1, "weight": 1}, {"user_id": 2, "weight": 1}],
    }
    token = security.create_access_token("123")
    response = client.post(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 201
    res = schemas.Expense(**response.json())

    data["id"] = res.id
    data["amount"] = 20
    data["title"] = "Test update"
    data["payer_id"] = 2
    data["beneficiaries"].append({"user_id": 3, "weight": 2})
    response = client.put(
        "/expense", headers={"Authorization": f"Bearer {token}"}, json=data
    )
    assert response.status_code == 200
    res = schemas.Expense(**response.json())
    try:
        assert res.amount == data["amount"]
        assert res.title == data["title"]
        assert res.id == data["id"]
        assert res.payer_id == data["payer_id"]
        benef_dicts = res.model_dump()["beneficiaries"]
        for d in benef_dicts:
            assert res.id == d.pop("expense_id")
        assert benef_dicts == [{**k, **{"amount": None}} for k in data["beneficiaries"]]
    finally:
        client.delete(
            "/expense",
            headers={"Authorization": f"Bearer {token}"},
            params={"expense_id": res.id},
        )
