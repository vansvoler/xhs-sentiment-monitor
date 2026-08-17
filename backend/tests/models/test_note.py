from datetime import datetime

from src.models.note import Note, NoteType


def test_legacy_note_type_is_normalized() -> None:
    note = Note.model_validate(
        {
            "note_id": "legacy-note",
            "title": "历史笔记",
            "content": "历史数据",
            "type": "note",
            "author": {"user_id": "author", "nickname": "作者"},
            "stats": {},
            "published_at": datetime(2026, 5, 7, 12, 29, 41),
        }
    )

    assert note.type is NoteType.NORMAL
