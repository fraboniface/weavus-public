import csv
from datetime import datetime, timedelta, UTC
from math import floor, log10
import os
import requests
from typing import Any
from zipfile import ZipFile

from fastapi import APIRouter, BackgroundTasks, Depends, HTTPException, status
from sqlalchemy.orm import Session

from .. import crud, schemas
from ..dependencies import (
    check_currency_code,
    event_exists,
    get_cache,
    get_current_user,
    get_db,
    user_has_access_rights,
)

router = APIRouter()


@router.post(
    "/expense", status_code=status.HTTP_201_CREATED, response_model=schemas.Expense
)
async def create_expense(
    expense: schemas.ExpenseCreate,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    await event_exists(db, expense.event_id)
    await user_has_access_rights(db, user.id, expense.event_id)
    db_expense = crud.create_expense(db, expense)
    # TODO: notification
    return db_expense


@router.put("/expense", response_model=schemas.Expense)
async def update_expense(
    expense: schemas.ExpenseUpdate,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_expense = crud.get_expense(db, expense.id)
    if db_expense is None:
        return HTTPException(
            status_code=status.HTTP_404_NOT_FOUND, detail="Expense does not exist"
        )
    await user_has_access_rights(db, user.id, db_expense.event_id)
    new_db_expense = crud.update_expense(db, expense, db_expense)
    # TODO: notification
    return new_db_expense


@router.delete("/expense/{expense_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_expense(
    expense_id: int,
    user: schemas.User = Depends(get_current_user),
    db: Session = Depends(get_db),
):
    db_expense = crud.get_expense(db, expense_id)
    if db_expense is not None:
        await user_has_access_rights(db, user.id, db_expense.event_id)
        crud.delete_expense(db, db_expense)
        # TODO: notification


@router.get("/exr/{source}/{target}", response_model=schemas.ExchangeRate)
async def get_exchange_rate(
    source: str,
    target: str,
    background_tasks: BackgroundTasks,
    cache: Any = Depends(get_cache),
):
    check_currency_code(source)
    check_currency_code(target)
    if source == target:
        return schemas.ExchangeRate(rate=1)

    if cache:
        if cache.exists("ecb_rates"):
            # if needed, set background task to update
            # we use download_date because the time delta between the current date and data_date varies (the data is not updated on weekends)
            # if we used data_date, every request in the morning or on weekends would trigger a refresh
            timestamp = cache.hget("ecb_rates", "timestamp")
            timestamp = datetime.fromisoformat(timestamp)
            if datetime.now(UTC) - timestamp > timedelta(days=1):
                background_tasks.add_task(refresh_ecb_rates, cache)

            rate_source = cache.hget("ecb_rates", source)
            rate_target = cache.hget("ecb_rates", target)
            if source == "EUR" and rate_target:
                return schemas.ExchangeRate(rate=float(rate_target), source="ECB")
            elif target == "EUR" and rate_source:
                rate = 1 / float(rate_source)
                return schemas.ExchangeRate(
                    rate=round_to_significant_digits(rate), source="ECB"
                )
            elif rate_source and rate_target:
                rate = float(rate_target) / float(rate_source)
                return schemas.ExchangeRate(
                    rate=round_to_significant_digits(rate), source="ECB"
                )
        else:
            background_tasks.add_task(refresh_ecb_rates, cache)

    return schemas.ExchangeRate()


def round_to_significant_digits(value: float, significant_digits=6):
    decimals = significant_digits - 1 - int(floor(log10(value)))
    return round(value, decimals)


def refresh_ecb_rates(cache):
    """
    Fetches the latest ECB reference rates and caches them in Redis.
    Would be a lot simpler with pandas, but I prefer to avoid adding a heavy dependency.
    See https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html
    """
    url = "https://www.ecb.europa.eu/stats/eurofxref/eurofxref.zip"
    tmp_filename = "ecb.zip"
    r = requests.get(url)
    if r.status_code == 200:
        with open(tmp_filename, "wb") as f:
            f.write(r.content)

        with ZipFile(tmp_filename) as zipf:
            zipf.extractall()

        csv_filename = zipf.namelist()[0]
        d = {}
        with open(csv_filename) as f:
            reader = csv.DictReader(f)
            for row in reader:
                d = row
                # there should be a single row
                # if there are more, keep the first
                break

        d = {k.strip(): v.strip() for k, v in d.items()}
        data_date = datetime.strptime(d["Date"], "%d %B %Y").date()
        del d["Date"]
        del d[""]
        d = {k: float(v) for k, v in d.items()}
        d["data_date"] = data_date.isoformat()
        d["timestamp"] = datetime.now(UTC).isoformat()

        cache.hset("ecb_rates", mapping=d)

        os.remove(tmp_filename)
        os.remove(csv_filename)
