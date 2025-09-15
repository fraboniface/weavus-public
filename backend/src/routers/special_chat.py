from fastapi import APIRouter, Depends, status
from sqlalchemy.orm import Session
from .. import crud, schemas
from ..dependencies import get_current_user, get_db

router = APIRouter()


@router.post("/special-message", status_code=status.HTTP_201_CREATED)
def create_feedback(
    feedback: schemas.SpecialMessage,
    db: Session = Depends(get_db),
    user: schemas.User = Depends(get_current_user),
):
    crud.create_feedback(db, user.id, feedback)


@router.patch("/special-chat/mark-as-read")
@router.get("/special-chat/mark-as-read")
def mark_special_chat_read(
    db: Session = Depends(get_db),
    user: schemas.User = Depends(get_current_user),
):
    crud.mark_special_chat_read(db, user.id)
