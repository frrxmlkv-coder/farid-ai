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
}


def build_system_prompt(feature: Feature, options: dict[str, str]) -> str:
    if feature.code == "translator":
        return feature.system_prompt.format(target_lang=options.get("target_lang", "English"))
    return feature.system_prompt
