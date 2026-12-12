"""End-to-end checks of the JSON contract in docs/api-contract.md."""

from datetime import timedelta

from services.dates import today_romania

TODAY = today_romania()
GYM = {
    "title": "Sala",
    "type": "activity",
    "minutes": 90,
    "app": None,
    "target": 3,
    "unit": "sesiuni",
    "start_date": (TODAY - timedelta(days=6)).isoformat(),
    "end_date": None,
}
INSTAGRAM = {**GYM, "title": "Max 1h Instagram", "type": "screen_limit", "minutes": 60, "app": "com.instagram.android"}


def test_goal_crud(client):
    created = client.post("/goals", json={**GYM, "user_id": "someone-else"}).json()
    assert created["id"] == "1"  # string, not a number
    assert created["user_id"] == "demo-user"  # never taken from the body

    assert client.get("/goals").json() == [created]

    updated = client.put("/goals/1", json={**created, "title": "Sala 2h"}).json()
    assert updated["title"] == "Sala 2h" and updated["id"] == "1"

    assert client.delete("/goals/1").status_code == 204
    assert client.get("/goals").json() == []
    assert client.delete("/goals/1").status_code == 404
    assert client.put("/goals/1", json=GYM).status_code == 404


def test_goal_validation_messages(client):
    response = client.post("/goals", json={**INSTAGRAM, "app": None})
    assert response.status_code == 400
    assert response.json()["detail"] == "Alege aplicația pe care vrei s-o limitezi."


def test_checkin_upsert_keeps_id(client):
    client.post("/goals", json=GYM)
    first = client.post("/checkin", json={"goal_id": "1", "date": TODAY.isoformat(), "done": False}).json()
    second = client.post("/checkin", json={"goal_id": "1", "date": TODAY.isoformat(), "done": True}).json()
    assert second["id"] == first["id"]
    assert second["done"] is True and second["ai_reply"]
    assert len(client.get("/checkin?goal_id=1").json()) == 1


def test_checkin_rules(client):
    client.post("/goals", json=INSTAGRAM)
    assert client.post("/checkin", json={"goal_id": "1", "date": TODAY.isoformat(), "done": True}).status_code == 400
    assert client.post("/checkin", json={"goal_id": "99", "date": TODAY.isoformat(), "done": True}).status_code == 404


def test_delete_goal_deletes_its_checkins(client):
    client.post("/goals", json=GYM)
    client.post("/checkin", json={"goal_id": "1", "date": TODAY.isoformat(), "done": True})
    client.delete("/goals/1")
    assert client.get("/checkin").json() == []


def test_screen_time_upsert_and_order(client):
    day = TODAY.isoformat()
    client.post("/screen-time", json=[{"date": day, "app": "a", "minutes": 10}])
    response = client.post(
        "/screen-time",
        json=[{"date": day, "app": "a", "minutes": 42, "app_label": "A"}, {"date": day, "app": "b", "minutes": 50}],
    )
    assert response.status_code == 204
    entries = client.get("/screen-time?days=7").json()
    assert [(e["app"], e["minutes"]) for e in entries] == [("b", 50), ("a", 42)]  # replaced, not added
    assert entries[1]["app_label"] == "A" and entries[0]["app_label"] is None
    assert client.post("/screen-time", json=[]).status_code == 204


def test_stats_shape(client):
    client.post("/goals", json=GYM)
    client.post("/goals", json=INSTAGRAM)
    client.post("/checkin", json={"goal_id": "1", "date": TODAY.isoformat(), "done": True})
    client.post("/screen-time", json=[{"date": TODAY.isoformat(), "app": "com.instagram.android", "minutes": 42}])
    stats = client.get("/stats").json()
    assert stats["invested_minutes"] == 90
    assert stats["mascot_state"] == "excited"
    instagram = stats["goals"][1]
    assert instagram == {
        "goal_id": "2",
        "title": "Max 1h Instagram",
        "type": "screen_limit",
        "percent": 70,
        "streak_days": 1,
        "done_today": True,
        "today_minutes": 42,
        "limit_minutes": 60,
    }
