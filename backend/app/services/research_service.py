from typing import List

from app.schemas.analysis import DetectionItem, EngineeringGuidance, ReferenceSource


ACCESS_DATE = "2026-12-05"

VERIFIED_SOURCES: List[ReferenceSource] = [
    ReferenceSource(
        title="ACI 224R-01: Control of Cracking in Concrete Structures",
        organization="American Concrete Institute (ACI)",
        url="https://www.concrete.org/Portals/0/Files/PDF/224R_01Ch3.pdf",
        accessed_date=ACCESS_DATE,
    ),
    ReferenceSource(
        title="FEMA P-154: Rapid Visual Screening of Buildings for Potential Seismic Hazards",
        organization="Federal Emergency Management Agency (FEMA)",
        url="https://www.fema.gov/sites/default/files/2020-07/fema_earthquakes_rapid-visual-screening-of-buildings-for-potential-seismic-hazards-a-handbook-third-edition-fema-p-154.pdf",
        accessed_date=ACCESS_DATE,
    ),
    ReferenceSource(
        title="FEMA P-957: Warning Signs of Overstress & When to Contact a Structural Engineer",
        organization="Federal Emergency Management Agency (FEMA)",
        url="https://www.fema.gov/sites/default/files/documents/fema957_snowload_guide.pdf?fs_ppc_ext=1670",
        accessed_date=ACCESS_DATE,
    ),
    ReferenceSource(
        title="FEMA Hazus-MH 2.1: Damage State Thresholds for Plaster and Masonry Cracks",
        organization="Federal Emergency Management Agency (FEMA)",
        url="https://www.fema.gov/sites/default/files/2020-09/fema_hazus_advanced-engineering-building-module_user-manual.pdf",
        accessed_date=ACCESS_DATE,
    ),
    ReferenceSource(
        title="Mass Concrete for Buildings and Bridges (EB547): Thermal & Shrinkage Cracking",
        organization="Portland Cement Association (PCA)",
        url="https://www.cement.org/wp-content/uploads/2024/08/EB547.pdf",
        accessed_date=ACCESS_DATE,
    ),
    ReferenceSource(
        title="Moisture in Basements: Foundation Wall Cracks, Causes and Solutions",
        organization="University of Minnesota Extension",
        url="https://extension.umn.edu/garden-and-home/home-maintenance/caring-for-a-home/moisture-in-basements-causes-and-solutions",
        accessed_date=ACCESS_DATE,
    ),
]


def build_engineering_guidance(detections: List[DetectionItem]) -> EngineeringGuidance:
    """
    تجهيز إرشادات هندسية عربية موثقة بناءً على المراجع الهندسية المعتمدة.
    يلتزم بعدم ادعاء تصنيف نوع الشرخ الإنشائي من نموذج الاكتشاف الثنائي (crack فقط).
    """
    orientations = sorted({d.orientation_hint for d in detections if d.orientation_hint})
    orientation_text = "، ".join(orientations) if orientations else "غير محدد"

    return EngineeringGuidance(
        classification_notice=(
            "تنبيه تقني: نموذج الذكاء الاصطناعي الحالي (YOLO26n-seg) مدرّب على فئة واحدة فقط (crack)، "
            "لذا فهو يكتشف وجود الشرخ ويحدد موقعه ومساحته واتجاهه الهندسي في الصورة، "
            "لكنه لا يحدد نوع الشرخ الإنشائي أو سببه الحقيقي بشكل قطعي."
        ),
        summary_ar=(
            f"تم رصد {len(detections)} شرخ/شروخ محتملة في الصورة بنمط اتجاه هندسي ظاهر: ({orientation_text}). "
            "تشير المراجع الهندسية إلى أن الشروخ في الحوائط والخرسانة قد تكون سطحية غير إنشائية (مثل شروخ الانكماش في اللياسة) "
            "أو مؤشرًا على إجهادات إنشائية أو هبوط في التربة؛ ولا يمكن الجزم بخطورتها دون معاينة ميدانية تقيس عرض الشرخ بالملليمتر وعمقه واستمرارية اتساعه."
        ),
        observed_pattern_ar=f"الاتجاه الهندسي المرصود من قناع التجزئة: {orientation_text}",
        possible_causes_ar=[
            "انكماش الجفاف (Drying Shrinkage) وفقدان الرطوبة السريع في الخرسانة أو طبقة اللياسة بعد التنفيذ (ACI 224R-01 / PCA EB547).",
            "الإجهادات الحرارية والتمدد والانكماش المقيد (Thermal Movement & External Restraint) عند تغير درجات الحرارة (PCA EB547).",
            "هبوط التربة أسفل الأساسات أو عدم كفاية دمك التربة المحيطة بالحوائط، أو ضغط التربة الطينية المنتفخة عند تشبعها بالمياه (University of Minnesota Extension).",
            "إجهادات القص أو الأحمال الزائدة أو تأثيرات زلزالية سابقة، وغالبًا ما تظهر كشروخ مائلة أو متقاطعة (X-cracks) في الحوائط الخرسانية أو المباني (FEMA P-154).",
        ],
        aggravating_factors_ar=[
            "تجمع المياه أو سوء تصريف الأمطار بجوار الأساسات مما يسبب تشبع التربة وتزايد الضغط الجانبي والهبوط (University of Minnesota Extension).",
            "تآكل حديد التسليح أو تدهور مونة البناء (Mortar Erosion) مع الرطوبة المستمرة (FEMA P-154).",
            "استمرار تغيرات الحرارة والرطوبة دون فواصل تمدد أو معالجة وقائية (ACI 224R-01).",
        ],
        remediation_options_ar=[
            "المراقبة والقياس الدوري: التحقق من عرض الشرخ؛ تصنف أدلة FEMA Hazus الشروخ الدقيقة في اللياسة الأقل من 3 مم (1/8 بوصة) عند زوايا الأبواب والنوافذ كأضرار طفيفة في الغالب، بينما تستلزم الشروخ الأوسع فحصًا أدق.",
            "تحسين الصرف السطحي وعزل الرطوبة حول الأساسات والميول الخارجية لتقليل تسرب المياه إلى التربة والحوائط (University of Minnesota Extension).",
            "للشروخ غير الإنشائية السطحية المستقرة: المعالجة السطحية بمواد مالئة مرنة أو مونة مناسبة بعد التأكد من ثبات الشرخ وعدم وجود سبب إنشائي، وفق مواصفات الصيانة.",
            "تنبيه: يُحظر تمامًا تنفيذ أي أعمال إزالة أو تكسير أو تدعيم لعناصر إنشائية (أعمدة، كمرات، حوائط حاملة) إلا تحت إشراف مهندس إنشائي مختص.",
        ],
        when_to_call_engineer_ar=[
            "إذا تجاوز عرض الشرخ 3 مم (1/8 بوصة) أو كان يزداد اتساعًا وطولًا بمرور الوقت (FEMA Hazus / P-154).",
            "إذا ظهر الشرخ بشكل مائل بزاوية أو متقاطع (X-cracks) في الحوائط الحاملة أو الخرسانية، أو صاحبه تآكل واضح في المونة أو الحديد (FEMA P-154).",
            "عند وجود علامات تحذيرية مرافقة مثل: صعوبة فتح أو غلق الأبواب والنوافذ، ميلان الأرضيات، ترخيم الأسقف أو الكمرات، أو سماع أصوات طقطقة (FEMA P-957).",
            "إذا تزامن الشرخ مع تسرب مستمر للمياه في البدروم أو الأساسات (University of Minnesota Extension).",
        ],
        safety_disclaimer_ar=(
            "إخلاء مسؤولية هندسية: هذا التقرير أداة مساعدة استرشادية تعتمد على التحليل البصري بالذكاء الاصطناعي "
            "ومراجع هندسية عامة، ولا يُغني بأي حال عن الفحص الميداني من قبل مهندس إنشائي مرخص."
        ),
        sources=VERIFIED_SOURCES,
    )
