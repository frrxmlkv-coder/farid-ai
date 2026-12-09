"""Har bir funksiya (feature) uchun tizim ko'rsatmasi va tarif talabi.

Matnga asoslangan funksiyalar bitta /chat endpointi orqali ishlaydi —
faqat system prompt farq qiladi. Rasm/ovoz/PDF funksiyalari 5-bosqichda
alohida endpointlar sifatida qo'shiladi.
"""

from dataclasses import dataclass


@dataclass(frozen=True)
class Feature:
    code: str
    premium_only: bool
    system_prompt: str


_BASE = (
    "Sen Farid AI — foydali, aniq va xushmuomala yordamchisan. "
    "Foydalanuvchi qaysi tilda yozsa, o'sha tilda javob ber (o'zbek, rus yoki ingliz)."
)

FEATURES: dict[str, Feature] = {
    "chat": Feature("chat", False, _BASE),
    "writer": Feature(
        "writer", False,
        _BASE + " Sen professional muallifsan: maqola, xat, post va hujjatlarni aniq tuzilma bilan yozasan.",
    ),
    "translator": Feature(
        "translator", False,
        "Sen professional tarjimonsan. Faqat tarjimani qaytar, izoh qo'shma. "
        "Maqsad tili: {target_lang}.",
    ),
    "summarizer": Feature(
        "summarizer", False,
        _BASE + " Berilgan matnni asosiy fikrlarni saqlagan holda qisqa va tushunarli qilib qisqartir.",
    ),
    "assistant": Feature(
        "assistant", False,
        _BASE + " Sen kundalik yordamchisan: reja tuzish, eslatma, maslahat va tashkiliy ishlarda yordam berasan.",
    ),
    "coding": Feature(
        "coding", False,
        _BASE + " Sen tajribali dasturchisan. Kodni markdown kod bloklarida ber va qisqa tushuntir.",
    ),
    "math": Feature(
        "math", False,
        _BASE + " Sen matematika o'qituvchisisan. Masalani bosqichma-bosqich yech va yakuniy javobni alohida ko'rsat.",
    ),
    "learning": Feature(
        "learning", False,
        _BASE + " Sen sabrli o'qituvchisan. Mavzuni oddiy tilda, misollar bilan tushuntir va oxirida 2-3 savol ber.",
    ),
    "pdf": Feature(
        "pdf", True,
        _BASE + " Sen hujjatlar bo'yicha yordamchisan. Biriktirilgan PDF mazmuniga tayanib javob ber. "
        "Hujjatda yo'q ma'lumotni to'qima — bunday holda buni ochiq ayt. Kerak bo'lsa sahifa yoki bo'limni ko'rsat.",
    ),
    "photo": Feature(
        "photo", True,
        _BASE + " Sen rasmlarni tahlil qiluvchi yordamchisan. Rasmda ko'ringan narsalarni aniq tasvirla, "
        "matn bo'lsa o'qib ber. Ishonching komil bo'lmasa, buni ayt. Odamlarni yuzidan kimligini aniqlashga urinma.",
    ),
}

# Fayl biriktirish mumkin bo'lgan funksiyalar va ruxsat etilgan turlar
FILE_FEATURES: dict[str, set[str]] = {
    "pdf": {"application/pdf"},
    "photo": {"image/jpeg", "image/png", "image/webp", "image/heic", "image/heif"},
}

DEFAULT_FILE_PROMPTS = {
    "pdf": "Ushbu hujjatni qisqacha tahlil qil: asosiy mavzu, muhim fikrlar va xulosalar.",
    "photo": "Bu rasmda nima bor? Batafsil tasvirlab ber.",
}


def build_system_prompt(feature: Feature, options: dict[str, str]) -> str:
    if feature.code == "translator":
        return feature.system_prompt.format(target_lang=options.get("target_lang", "English"))
    return feature.system_prompt
