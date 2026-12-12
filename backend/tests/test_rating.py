"""Uji rumus rating performa musim (0-10).

Jalankan:

    cd backend
    .venv/Scripts/python.exe -m pytest -q tests/test_rating.py
"""

from __future__ import annotations

import pytest
from fastapi.testclient import TestClient

from app.main import app
from app.services.model_registry import get_registry
from app.services.rating_service import (
    FULL_CREDIT_MINUTES,
    RATING_WEIGHTS,
    apply_ratings,
    inverted_features,
    minutes_reliability,
    rating_for,
)

PREFIX = "/api/v1"


@pytest.fixture(scope="module")
def client() -> TestClient:
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(scope="module")
def registry():
    return get_registry()


# ---------------------------------------------------------------------------
# 1. Bentuk bobot
# ---------------------------------------------------------------------------


def test_setiap_arketipe_punya_bobot():
    assert set(RATING_WEIGHTS) == {"GK", "CB", "FB", "DM", "CM", "AM", "W", "ST"}


def test_bobot_positif():
    for archetype, weights in RATING_WEIGHTS.items():
        assert weights, f"{archetype} tidak punya bobot"
        assert all(weight > 0 for weight in weights.values()), archetype


def test_kiper_dinilai_dari_metrik_kiper():
    assert set(RATING_WEIGHTS["GK"]) == {"save_pct", "ga_p90", "cs_pct"}


def test_bek_tidak_dinilai_dari_gol():
    weights = RATING_WEIGHTS["CB"]
    defensive = weights["int_p90"] + weights["tklw_p90"]
    assert defensive > weights["npg_p90"] + weights["ast_p90"]


def test_striker_dinilai_dari_gol():
    weights = RATING_WEIGHTS["ST"]
    assert weights["npg_p90"] > max(weights.values()) * 0.9
    assert weights["npg_p90"] > weights["tklw_p90"] + weights["int_p90"]


def test_arah_terbalik_dari_metadata(registry):
    inverted = inverted_features(registry.metadata.good_dir)
    assert {"fls_p90", "off_p90", "ga_p90"} <= inverted
    assert "npg_p90" not in inverted


# ---------------------------------------------------------------------------
# 2. Koreksi menit
# ---------------------------------------------------------------------------


def test_faktor_menit_penuh_setelah_1800():
    assert minutes_reliability(FULL_CREDIT_MINUTES) == 1.0
    assert minutes_reliability(3420) == 1.0
    assert minutes_reliability(0) == 0.0


def test_menit_sedikit_ditarik_ke_titik_netral():
    percentiles = {"npg_p90": 95.0, "ast_p90": 90.0, "sh_p90": 95.0, "sot_p90": 95.0}
    sedikit = rating_for(
        {"archetype": "ST", "percentiles": percentiles, "minutes": 450},
        {"npg_p90": 1, "ast_p90": 1, "sh_p90": 1, "sot_p90": 1},
    )
    penuh = rating_for(
        {"archetype": "ST", "percentiles": percentiles, "minutes": 2400},
        {"npg_p90": 1, "ast_p90": 1, "sh_p90": 1, "sot_p90": 1},
    )
    assert sedikit < penuh
    assert abs(sedikit - 6.5) < abs(penuh - 6.5)


def test_persentil_median_mendekati_netral():
    percentiles = {feature: 50.0 for feature in RATING_WEIGHTS["CB"]}
    rating = rating_for({"archetype": "CB", "percentiles": percentiles, "minutes": 2400})
    assert rating == pytest.approx(6.5, abs=0.05)


def test_statistik_terbalik_tidak_menaikkan_rating():
    bagus = {feature: 50.0 for feature in RATING_WEIGHTS["CB"]}
    bagus["fls_p90"] = 0.0  # jarang melanggar: persentil rendah itu bagus
    buruk = {feature: 50.0 for feature in RATING_WEIGHTS["CB"]}
    buruk["fls_p90"] = 100.0  # paling sering melanggar

    rating_bagus = rating_for({"archetype": "CB", "percentiles": bagus, "minutes": 2400})
    rating_buruk = rating_for({"archetype": "CB", "percentiles": buruk, "minutes": 2400})
    assert rating_bagus > rating_buruk


# ---------------------------------------------------------------------------
# 3. Data asli
# ---------------------------------------------------------------------------


def test_semua_pemain_punya_rating_0_sampai_10(registry):
    ratings = [player["rating"] for player in registry.players]
    assert all(rating is not None for rating in ratings)
    assert all(0.0 <= rating <= 10.0 for rating in ratings)


def test_arketipe_tak_dikenal_dapat_none():
    assert rating_for({"archetype": "XX", "percentiles": {}, "minutes": 900}) is None


def test_apply_ratings_mengisi_field():
    players = [
        {
            "archetype": "GK",
            "minutes": 2700,
            "percentiles": {"save_pct": 90.0, "ga_p90": 10.0, "cs_pct": 80.0},
        }
    ]
    apply_ratings(players)
    assert 8.0 < players[0]["rating"] <= 10.0


def test_kiper_terbaik_bukan_yang_paling_sering_kebobolan(registry):
    keepers = [player for player in registry.players if player["archetype"] == "GK"]
    terbaik = max(keepers, key=lambda player: player["rating"])
    assert terbaik["percentiles"]["ga_p90"] < 50.0


def test_api_mengirim_rating(client: TestClient):
    body = client.get(f"{PREFIX}/players", params={"limit": 5}).json()
    assert body["players"]
    for player in body["players"]:
        assert isinstance(player["rating"], float)
        assert 0.0 <= player["rating"] <= 10.0

    detail = client.get(f"{PREFIX}/players/{body['players'][0]['id']}").json()
    assert detail["rating"] == pytest.approx(body["players"][0]["rating"])
