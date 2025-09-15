from datetime import datetime
from sqlalchemy import delete
from sqlalchemy.orm import Session
from .. import models, schemas


def get_expense(db: Session, expense_id: int) -> models.Expense | None:
    return db.get(models.Expense, expense_id)


def create_expense(db: Session, expense: schemas.ExpenseCreate) -> models.Expense:
    kwargs = expense.model_dump()
    db_expense = models.Expense(
        **{k: v for k, v in kwargs.items() if k != "beneficiaries"}
    )
    db_expense.created_at = datetime.utcnow()
    db.add(db_expense)
    db.commit()
    db.refresh(db_expense)
    db_expense_beneficiaries = [
        models.ExpenseBeneficiary(
            expense_id=db_expense.id,
            user_id=eb.user_id,
            weight=eb.weight,
            amount=eb.amount,
        )
        for eb in expense.beneficiaries
    ]
    db.add_all(db_expense_beneficiaries)
    db.commit()
    db.refresh(db_expense)
    return db_expense


def update_expense(
    db: Session, expense: schemas.ExpenseUpdate, db_expense: models.Expense
) -> models.Expense:
    db_expense.payer_id = expense.payer_id
    db_expense.title = expense.title
    db_expense.amount = expense.amount
    db_expense.currency = expense.currency
    db_expense.exchange_rate = expense.exchange_rate
    db_expense.date = expense.date
    db_expense.expense_type = expense.expense_type
    db_expense.hidden = expense.hidden
    db_expense.updated_at = datetime.utcnow()
    db.add(db_expense)

    new_beneficiaries = [
        models.ExpenseBeneficiary(
            expense_id=db_expense.id,
            user_id=eb.user_id,
            weight=eb.weight,
            amount=eb.amount,
        )
        for eb in expense.beneficiaries
    ]

    stmt = delete(models.ExpenseBeneficiary).filter_by(expense_id=db_expense.id)
    db.execute(stmt)
    db.add_all(new_beneficiaries)
    db.commit()
    db.refresh(db_expense)
    return db_expense


def delete_expense(db: Session, expense: models.Expense) -> None:
    db.delete(expense)
    db.commit()
