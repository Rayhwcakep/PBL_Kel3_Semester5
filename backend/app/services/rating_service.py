"""Rating performa musim 0-10 per pemain.

Rating ini meniru cara situs statistik sepak bola memberi nilai pemain
(WhoScored/FotMob/Sofascore): satu angka 0-10 yang **berbobot sesuai peran**,
bukan rata-rata gol dan assist. Situs-situs itu tidak mempublikasikan bobot
mereka, jadi bobot di sini diturunkan dari dua hal yang memang ada di proyek:

- `feature_weights` pada artefak KNN (statistik mana yang penting per peran),
- logika peran itu sendiri (bek dinilai dari bertahan, striker dari gol).

Tiga langkah:

1. **Persentil yang sudah dibetulkan arahnya.** Persentil tiap statistik di
   antara pemain searketipe (0-100) diambil dari dataset. Statistik yang makin
   kecil makin baik (`fls_p90`, `off_p90`, `ga_p90`) dibalik menjadi
   `100 - persentil` supaya semua sumbu searah: makin besar makin baik.

2. **Rata-rata berbobot.** Bobot tiap arketipe dinormalisasi agar jumlahnya 1,
   sehingga hasilnya tetap 0-100 berapa pun jumlah statistik yang dipakai.

3. **Koreksi menit bermain.** Pemain dengan 700 menit tidak boleh menyamai
   pemain dengan 2.400 menit. Faktor `sqrt(menit / 1800)` (maksimal 1) menarik
   skornya menuju persentil 50 selama menitnya masih sedikit, jadi pemain yang
   belum terbukti tidak langsung naik ke puncak.
"""

from __future__ import annotations

import math
from typing import Any

#: Bobot mentah per arketipe. Angka besar = statistik itu lebih menentukan
#: penilaian peran tersebut. Dinormalisasi saat dipakai.
RATING_WEIGHTS: dict[str, dict[str, float]] = {
    "ST": {
        "npg_p90": 3.0,
        "ast_p90": 1.2,
        "sh_p90": 1.5,
        "sot_p90": 1.5,
        "crs_p90": 0.3,
        "int_p90": 0.2,
        "tklw_p90": 0.3,
        "fls_p90": 0.4,
        "fld_p90": 0.2,
        "off_p90": 0.4,
    },
    "W": {
        "npg_p90": 2.2,
        "ast_p90": 2.0,
        "sh_p90": 1.4,
        "sot_p90": 0.9,
        "crs_p90": 1.3,
        "int_p90": 0.3,
        "tklw_p90": 0.5,
        "fls_p90": 0.4,
        "fld_p90": 0.4,
        "off_p90": 0.4,
    },
    "AM": {
        "npg_p90": 1.6,
        "ast_p90": 2.4,
        "sh_p90": 1.4,
        "sot_p90": 0.9,
        "crs_p90": 1.1,
        "int_p90": 0.5,
        "tklw_p90": 0.6,
        "fls_p90": 0.4,
        "fld_p90": 0.5,
        "off_p90": 0.4,
    },
    "CM": {
        "npg_p90": 1.0,
        "ast_p90": 1.8,
        "sh_p90": 0.9,
        "sot_p90": 0.5,
        "crs_p90": 0.9,
        "int_p90": 1.4,
        "tklw_p90": 1.4,
        "fls_p90": 0.6,
        "fld_p90": 0.5,
        "off_p90": 0.4,
    },
    "DM": {
        "npg_p90": 0.5,
        "ast_p90": 1.2,
        "sh_p90": 0.5,
        "sot_p90": 0.3,
        "crs_p90": 0.5,
        "int_p90": 2.2,
        "tklw_p90": 2.4,
        "fls_p90": 1.0,
        "fld_p90": 0.5,
        "off_p90": 0.5,
    },
    "FB": {
        "npg_p90": 0.4,
        "ast_p90": 1.4,
        "sh_p90": 0.4,
        "sot_p90": 0.3,
        "crs_p90": 1.8,
        "int_p90": 1.5,
        "tklw_p90": 1.9,
        "fls_p90": 0.7,
        "fld_p90": 0.4,
        "off_p90": 0.4,
    },
    "CB": {
        "npg_p90": 0.3,
        "ast_p90": 0.4,
        "sh_p90": 0.3,
        "sot_p90": 0.2,
        "crs_p90": 0.4,
        "int_p90": 2.4,
        "tklw_p90": 2.6,
        "fls_p90": 1.6,
        "fld_p90": 0.6,
        "off_p90": 0.9,
    },
    "GK": {
        "save_pct": 4.5,
        "ga_p90": 3.0,
        "cs_pct": 2.5,
    },
}

#: Statistik yang makin kecil makin baik. Dipakai bila metadata model gagal
#: dimuat, supaya arah penilaian tidak berbalik.
DEFAULT_INVERTED: frozenset[str] = frozenset({"fls_p90", "off_p90", "ga_p90"})

#: Nilai persentil netral bila sebuah statistik tidak tersedia.
NEUTRAL_PERCENTILE: float = 50.0

#: Skor netral (persentil 50). Pemain dengan menit sedikit ditarik ke sini.
NEUTRAL_SCORE: float = 50.0

#: Menit yang dianggap cukup untuk menilai satu musim penuh.
FULL_CREDIT_MINUTES: float = 1800.0


def inverted_features(good_dir: dict[str, int] | None) -> frozenset[str]:
    """Statistik dengan arah terbalik, diambil dari `good_dir` metadata."""
    if not good_dir:
        return DEFAULT_INVERTED
    keys = {key for key, direction in good_dir.items() if int(direction) < 0}
    return frozenset(keys) if keys else DEFAULT_INVERTED


def percentile_score(
    percentiles: dict[str, float],
    weights: dict[str, float],
    inverted: frozenset[str],
) -> float:
    """Rata-rata berbobot persentil yang sudah searah (0-100)."""
    total_weight = sum(weights.values())
    if total_weight <= 0:
        return NEUTRAL_PERCENTILE

    total = 0.0
    for feature, weight in weights.items():
        value = float(percentiles.get(feature, NEUTRAL_PERCENTILE))
        value = min(max(value, 0.0), 100.0)
        total += weight * (100.0 - value if feature in inverted else value)
    return total / total_weight


def minutes_reliability(minutes: float | None) -> float:
    """Faktor 0-1 dari menit bermain; 1.0 mulai 1.800 menit."""
    played = max(float(minutes or 0.0), 0.0)
    return min(1.0, math.sqrt(played / FULL_CREDIT_MINUTES))


def season_rating(score: float, minutes: float | None) -> float:
    """Skor persentil 0-100 + menit bermain -> rating 0-10."""
    adjusted = NEUTRAL_SCORE + (score - NEUTRAL_SCORE) * minutes_reliability(minutes)
    return round(3.0 + 7.0 * adjusted / 100.0, 2)


def rating_for(
    player: dict[str, Any],
    good_dir: dict[str, int] | None = None,
) -> float | None:
    """Rating 0-10 satu pemain, atau `None` bila arketipenya tidak dikenal."""
    weights = RATING_WEIGHTS.get(str(player.get("archetype", "")))
    if not weights:
        return None

    score = percentile_score(
        player.get("percentiles") or {},
        weights,
        inverted_features(good_dir),
    )
    return season_rating(score, player.get("minutes"))


def apply_ratings(
    players: list[dict[str, Any]],
    good_dir: dict[str, int] | None = None,
) -> None:
    """Isi `player["rating"]` untuk seluruh pemain, di tempat."""
    inverted = inverted_features(good_dir)
    for player in players:
        weights = RATING_WEIGHTS.get(str(player.get("archetype", "")))
        if not weights:
            player["rating"] = None
            continue

        score = percentile_score(player.get("percentiles") or {}, weights, inverted)
        player["rating"] = season_rating(score, player.get("minutes"))
