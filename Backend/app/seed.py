"""The 10 challenges of file 02 (placeholder titles until the team's final list)."""
from sqlalchemy.orm import Session

from .models import Challenge

CHALLENGES = [
    ("walk_20", "20-minute walk", "Leave your phone at home and walk for 20 minutes.", 20),
    ("stretch_10", "10-minute stretching", "Stand up and stretch for 10 minutes.", 10),
    ("read_15", "Read 15 pages of a book", "A real book or an e-reader. No feeds in between.", 20),
    ("no_phone_meal", "Eat a meal without your phone", "Put the phone in another room while you eat.", 30),
    ("tidy_15", "Tidy your room", "Spend 15 minutes putting things in order.", 15),
    ("call_friend", "Call a friend or family member", "Call someone instead of scrolling.", 15),
    ("focus_25", "One 25-minute focus session (Pomodoro)", "Pick one task, set a 25-minute timer, phone face down.", 25),
    ("water_plan", "Drink 6 glasses of water today", "Keep a bottle next to you and count the glasses.", None),
    ("outside_10", "10 minutes outside, no screen", "Go outside and leave the screen off.", 10),
    ("journal_5", "Write 5 lines about your day", "On paper or in a notes app, just 5 lines.", 5),
]


def seed_challenges(db: Session) -> None:
    for i, (code, title, desc, mins) in enumerate(CHALLENGES):
        c = db.get(Challenge, code) or Challenge(code=code)
        c.title, c.description, c.duration_min, c.position = title, desc, mins, i
        db.add(c)
    db.commit()
