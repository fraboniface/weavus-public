from datetime import datetime, timedelta
from src import database, models
from .utils import make_event, make_user, make_user_event


FAKE_USERS = {
    1: {"username": "123", "firstname": "Antoine", "lastname": "Dupont"},
    2: {"username": "456", "firstname": "Lucie", "lastname": "Jolie"},
    3: {"username": "789", "firstname": "François", "lastname": "Bo"},
    4: {"username": "147", "firstname": "Jane", "lastname": "Doe"},
}

start = datetime(year=2022, month=9, day=15)
end = start + timedelta(days=2)
FAKE_EVENTS = {
    1: {
        "title": "Dinner",
        "organizer_id": 1,
        "invited_ids": [2],
        "start": start,
        "end": end,
    },
    2: {"title": "Weekend", "organizer_id": 2, "invited_ids": [1]},
    3: {"title": "Holidays", "organizer_id": 1, "invited_ids": []},
}

"""
The above data translate to these users_events.

USERS \ EVENTS  | 1 | 2 | 3 |
-----------------------------
1               | a | g | a |
2               | g | a |   |
3               |   |   |   |

a = admin
g = guest
"""

""" UNCOMMENT WHEN RUNNING UNIT TESTS, TOO ANNOYING FOR MANUAL LOCAL TESTS (KEEPS ERASING DB)
def pytest_sessionstart():
    models.Base.metadata.drop_all(bind=database.engine)
    models.Base.metadata.create_all(bind=database.engine)

    with database.SessionLocal() as db:
        for i, data in FAKE_USERS.items():
            u = make_user(data)
            db.add(u)

        db.commit()

    with database.SessionLocal() as db:
        for i, data in FAKE_EVENTS.items():
            e = make_event(data)
            db.add(e)
            organizer_id = data["organizer_id"]
            invited_ids = data["invited_ids"]
            organizer_ue = make_user_event(
                user_id=organizer_id, event_id=i, is_organizer=True
            )
            db.add(organizer_ue)
            for j in invited_ids:
                ue = make_user_event(user_id=j, event_id=i, is_organizer=False)
                db.add(ue)

        db.commit()


def pytest_sessionfinish():
    models.Base.metadata.drop_all(bind=database.engine)
"""
