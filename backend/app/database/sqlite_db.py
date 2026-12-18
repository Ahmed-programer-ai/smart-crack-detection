import json
import sqlite3
from pathlib import Path
from typing import Any, Dict, List, Optional

from app.core.config import settings
from app.schemas.analysis import DetectionItem, EngineeringGuidance, InspectionRecord


def _model_to_dict(obj: Any) -> Dict[str, Any]:
    if hasattr(obj, "model_dump"):
        return obj.model_dump()
    return obj.dict()


def _model_to_json(obj: Any) -> str:
    if hasattr(obj, "model_dump_json"):
        return obj.model_dump_json()
    return obj.json(ensure_ascii=False)


class InspectionDatabase:
    """إدارة قاعدة بيانات SQLite لحفظ نتائج الفحوصات واسترجاعها وحذفها."""

    def __init__(self, db_path: Optional[str] = None) -> None:
        self.db_path = Path(db_path or settings.DATABASE_PATH)

    def init_db(self) -> None:
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS inspections (
                    inspection_id TEXT PRIMARY KEY,
                    created_at TEXT NOT NULL,
                    crack_detected INTEGER NOT NULL,
                    crack_count INTEGER NOT NULL,
                    max_confidence REAL,
                    detections_json TEXT NOT NULL,
                    annotated_image TEXT,
                    original_image TEXT,
                    analysis_json TEXT
                )
                """
            )
            conn.commit()

    def save_inspection(self, record: InspectionRecord) -> None:
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(
                """
                INSERT OR REPLACE INTO inspections (
                    inspection_id,
                    created_at,
                    crack_detected,
                    crack_count,
                    max_confidence,
                    detections_json,
                    annotated_image,
                    original_image,
                    analysis_json
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
                """,
                (
                    record.inspection_id,
                    record.created_at,
                    1 if record.crack_detected else 0,
                    record.crack_count,
                    record.max_confidence,
                    json.dumps(
                        [_model_to_dict(d) for d in record.detections],
                        ensure_ascii=False,
                    ),
                    record.annotated_image,
                    record.original_image,
                    _model_to_json(record.analysis) if record.analysis else None,
                ),
            )
            conn.commit()

    def _row_to_record(self, row: sqlite3.Row) -> InspectionRecord:
        detections_raw = json.loads(row["detections_json"])
        detections = [DetectionItem(**item) for item in detections_raw]
        analysis = (
            EngineeringGuidance(**json.loads(row["analysis_json"]))
            if row["analysis_json"]
            else None
        )
        return InspectionRecord(
            inspection_id=row["inspection_id"],
            created_at=row["created_at"],
            crack_detected=bool(row["crack_detected"]),
            crack_count=row["crack_count"],
            max_confidence=row["max_confidence"],
            detections=detections,
            annotated_image=row["annotated_image"],
            original_image=row["original_image"],
            analysis=analysis,
        )

    def get_inspection(self, inspection_id: str) -> Optional[InspectionRecord]:
        with sqlite3.connect(self.db_path) as conn:
            conn.row_factory = sqlite3.Row
            cur = conn.execute(
                "SELECT * FROM inspections WHERE inspection_id = ?", (inspection_id,)
            )
            row = cur.fetchone()
            return self._row_to_record(row) if row else None

    def list_inspections(self, limit: int = 50) -> List[InspectionRecord]:
        with sqlite3.connect(self.db_path) as conn:
            conn.row_factory = sqlite3.Row
            cur = conn.execute(
                "SELECT * FROM inspections ORDER BY created_at DESC LIMIT ?", (limit,)
            )
            return [self._row_to_record(row) for row in cur.fetchall()]

    def delete_inspection(self, inspection_id: str) -> Optional[InspectionRecord]:
        existing = self.get_inspection(inspection_id)
        if not existing:
            return None
        with sqlite3.connect(self.db_path) as conn:
            conn.execute(
                "DELETE FROM inspections WHERE inspection_id = ?", (inspection_id,)
            )
            conn.commit()
        return existing


inspection_db = InspectionDatabase()
