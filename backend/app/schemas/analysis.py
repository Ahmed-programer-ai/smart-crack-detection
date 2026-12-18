from typing import List, Optional
from pydantic import BaseModel, Field


class BoundingBox(BaseModel):
    x: int = Field(..., description="الإحداثي الأفقي لبداية الصندوق بالبكسل")
    y: int = Field(..., description="الإحداثي الرأسي لبداية الصندوق بالبكسل")
    width: int = Field(..., description="عرض الصندوق بالبكسل")
    height: int = Field(..., description="ارتفاع الصندوق بالبكسل")


class DetectionItem(BaseModel):
    class_name: str = Field(..., description="اسم الفئة المدعومة من النموذج (crack)")
    confidence: float = Field(..., ge=0.0, le=1.0, description="درجة الثقة")
    bounding_box: BoundingBox
    mask_area_pixels: int = Field(..., ge=0, description="مساحة قناع الشرخ بالبكسل")
    orientation_hint: str = Field(
        ...,
        description="اتجاه هندسي تقريبي محسوب من القناع فقط (ليس تصنيفًا إنشائيًا)",
    )


class ReferenceSource(BaseModel):
    title: str
    organization: str
    url: str
    accessed_date: str


class EngineeringGuidance(BaseModel):
    classification_notice: str = Field(
        ...,
        description="توضيح صريح بأن النموذج يكتشف وجود الشرخ فقط ولا يحدد نوعه الإنشائي",
    )
    summary_ar: str
    observed_pattern_ar: str
    possible_causes_ar: List[str]
    aggravating_factors_ar: List[str]
    remediation_options_ar: List[str]
    when_to_call_engineer_ar: List[str]
    safety_disclaimer_ar: str
    sources: List[ReferenceSource]


class AnalyzeResponse(BaseModel):
    success: bool = True
    inspection_id: Optional[str] = None
    created_at: str
    crack_detected: bool
    crack_count: int = 0
    message_ar: str
    safety_notice_ar: str
    image_width: int
    image_height: int
    detections: List[DetectionItem] = []
    annotated_image: Optional[str] = None
    original_image: Optional[str] = None
    analysis: Optional[EngineeringGuidance] = None


class InspectionRecord(BaseModel):
    inspection_id: str
    created_at: str
    crack_detected: bool
    crack_count: int
    max_confidence: Optional[float] = None
    detections: List[DetectionItem] = []
    annotated_image: Optional[str] = None
    original_image: Optional[str] = None
    analysis: Optional[EngineeringGuidance] = None


class HealthResponse(BaseModel):
    status: str
    model_loaded: bool
    model_name: str
    model_task: str
    supported_classes: List[str]
    input_shape: List[int]
    version: str


class DeleteResponse(BaseModel):
    success: bool
    message_ar: str
