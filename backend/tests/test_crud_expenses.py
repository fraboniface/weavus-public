from datetime import datetime
from src.crud.expenses import create_expense, update_expense
from src import enums, schemas
from .utils import db
from . import utils


def test_create_expense(db):
    date = datetime.now()
    user_id = 1
    amount = 100
    beneficiaries = [
        schemas.ExpenseBeneficiaryCreate(user_id=user_id, weight=2),
        schemas.ExpenseBeneficiaryCreate(user_id=2, weight=1),
    ]
    expense = schemas.ExpenseCreate(
        event_id=1,
        payer_id=user_id,
        title="Test",
        amount=amount,
        currency="EUR",
        date=date,
        expense_type=enums.ExpenseType.EXPENSE,
        beneficiaries=beneficiaries,
    )

    db_expense = create_expense(db, expense)
    try:
        utils.assess_expense(db_expense, expense)
    finally:
        db.delete(db_expense)
        db.commit()


def test_update_expense(db):
    date = datetime.now()
    user_id = 1
    amount = 100
    beneficiaries = [
        schemas.ExpenseBeneficiaryCreate(user_id=user_id, weight=2),
        schemas.ExpenseBeneficiaryCreate(user_id=2, weight=1),
    ]
    expense = schemas.ExpenseCreate(
        event_id=1,
        payer_id=user_id,
        title="Test create",
        amount=amount,
        currency="EUR",
        date=date,
        expense_type=enums.ExpenseType.EXPENSE,
        beneficiaries=beneficiaries,
    )

    db_expense = create_expense(db, expense)

    new_expense = schemas.ExpenseUpdate(
        id=db_expense.id,
        payer_id=2,
        title="Test update",
        amount=20,
        currency="EUR",
        date=date,
        expense_type=enums.ExpenseType.EXPENSE,
        beneficiaries=[
            schemas.ExpenseBeneficiaryCreate(user_id=user_id, weight=1),
            schemas.ExpenseBeneficiaryCreate(user_id=2, weight=1),
            schemas.ExpenseBeneficiaryCreate(user_id=3, weight=1),
        ],
    )
    new_db_expense = update_expense(db, new_expense, db_expense)
    try:
        utils.assess_expense(new_db_expense, new_expense, update=True)
    finally:
        db.delete(new_db_expense)
        db.commit()
