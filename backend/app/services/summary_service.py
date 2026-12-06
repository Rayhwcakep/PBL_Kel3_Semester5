"""Ringkasan dataset untuk angka di beranda.

Beranda hanya butuh total pemain dan jumlah liga. Sebelumnya angka itu
diambil dari seluruh daftar pemain (1.999 baris, sekitar 1,5 MB), jadi
endpoint ini mengirim angka kecil saja.
"""

from __future__ import annotations

from app.schemas.meta import SummaryResponse
from app.services.model_registry import get_registry

#: Musim dataset. Dataset adalah satu potret FBref + Transfermarkt 2025/26
#: (lihat README), jadi nilainya tetap dan disimpan di satu tempat.
DATASET_SEASON = "2025/26"


def dataset_summary() -> SummaryResponse:
    """Hitung total pemain, jumlah liga, dan musim dataset."""
    players = get_registry().players
    leagues = sorted(
        {player.get("league") or "" for player in players} - {""}
    )
    return SummaryResponse(
        total_players=len(players),
        league_count=len(leagues),
        leagues=leagues,
        season=DATASET_SEASON,
    )
