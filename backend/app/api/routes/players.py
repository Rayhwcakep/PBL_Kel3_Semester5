"""Endpoint daftar dan detail pemain."""

from __future__ import annotations

from typing import Literal

from fastapi import APIRouter, HTTPException, Query

from app.schemas.player import PlayerDetailOut, PlayerOut, PlayersResponse
from app.schemas.scouting import PlayerFilter
from app.services.model_registry import get_registry

router = APIRouter(prefix="/players", tags=["players"])

#: Jumlah pemain per halaman bila klien tidak menyebut `limit`.
#: Satu halaman 300 pemain sekitar 230 KB; seluruh dataset 1.999 pemain
#: sekitar 1,5 MB, terlalu berat untuk data seluler.
DEFAULT_PAGE_SIZE = 300

#: Batas atas `limit`. Dipakai layar yang memang butuh seluruh dataset
#: (mis. filter Discover), bukan pemuatan awal beranda.
MAX_PAGE_SIZE = 2000

#: Kelompok posisi kasar yang tersedia pada dataset (`position_group`).
_POSITION_GROUPS = ("GK", "DF", "MF", "FW")

# Label `position` dataset (Transfermarkt) yang masuk ke tiap kode posisi.
# Harus sama dengan `playerPositionMatches` di `lib/data/models/player_query.dart`.
_POSITION_MATCHES: dict[str, list[str]] = {
    "CF": ["Centre-Forward"],
    "ST": ["Centre-Forward", "Second Striker"],
    "RW": ["Right Winger"],
    "RM": ["Right Midfield"],
    "LW": ["Left Winger"],
    "LM": ["Left Midfield"],
    "AM": ["Attacking Midfield"],
    "CM": ["Central Midfield"],
    "DM": ["Defensive Midfield"],
    "CB": ["Centre-Back"],
    "LB": ["Left-Back"],
    "RB": ["Right-Back"],
    "GK": ["Goalkeeper"],
}


@router.get("", response_model=PlayersResponse, summary="Daftar pemain (dengan filter)")
def list_players(
    archetype: str | None = Query(None, description="Kode arketipe, mis. 'ST'."),
    position: str | None = Query(
        None,
        description="Kode posisi spesifik, mis. 'CF', 'ST', 'RW', 'RM'.",
    ),
    league: str | None = Query(None, description="Cocokkan sebagian nama liga."),
    position_group: str | None = Query(
        None,
        description="Kelompok posisi: 'GK', 'DF', 'MF', atau 'FW'.",
    ),
    sort: Literal["rating"] | None = Query(
        None,
        description=(
            "Kolom pengurutan. 'rating' mengurutkan seluruh dataset lebih dulu "
            "sebelum dipotong, jadi peringkat tidak bergantung pada halaman."
        ),
    ),
    order: Literal["asc", "desc"] = Query(
        "desc",
        description="Arah pengurutan saat `sort` diisi.",
    ),
    max_age: int | None = Query(None, ge=15, le=45),
    min_age: int | None = Query(None, ge=15, le=45),
    max_value_eur: float | None = Query(None, ge=0),
    search: str | None = Query(None, description="Cari sebagian nama pemain atau klub."),
    offset: int = Query(0, ge=0),
    limit: int = Query(
        DEFAULT_PAGE_SIZE,
        ge=1,
        le=MAX_PAGE_SIZE,
        description=(
            "Jumlah pemain per halaman (bawaan 300). "
            "Naikkan sampai 2000 bila layar butuh seluruh dataset."
        ),
    ),
) -> PlayersResponse:
    registry = get_registry()
    metadata = registry.metadata
    if metadata is None:
        raise HTTPException(status_code=503, detail="Metadata model belum dimuat.")

    if archetype is not None and archetype not in metadata.archetypes:
        raise HTTPException(
            status_code=400,
            detail=f"Arketipe '{archetype}' tidak dikenal. Pilihan: {sorted(metadata.archetypes)}",
        )

    items = registry.players
    if archetype:
        items = [player for player in items if player["archetype"] == archetype]
    if position:
        labels = _POSITION_MATCHES.get(position.upper())
        if labels is None:
            raise HTTPException(
                status_code=400,
                detail=(
                    f"Posisi '{position}' tidak dikenal. "
                    f"Pilihan: {sorted(_POSITION_MATCHES)}"
                ),
            )
        items = [
            player for player in items if (player.get("position") or "") in labels
        ]
    if league:
        needle = league.lower()
        items = [player for player in items if needle in (player.get("league") or "").lower()]
    if position_group:
        group = position_group.upper()
        if group not in _POSITION_GROUPS:
            raise HTTPException(
                status_code=400,
                detail=(
                    f"Kelompok posisi '{position_group}' tidak dikenal. "
                    f"Pilihan: {list(_POSITION_GROUPS)}"
                ),
            )
        items = [
            player
            for player in items
            if (player.get("position_group") or "").upper() == group
        ]
    if max_age is not None:
        items = [player for player in items if (player.get("age") or 0) <= max_age]
    if min_age is not None:
        items = [player for player in items if (player.get("age") or 0) >= min_age]
    if max_value_eur is not None:
        items = [
            player
            for player in items
            if player.get("market_value_eur") is not None
            and player["market_value_eur"] <= max_value_eur
        ]
    if search:
        needle = search.lower()
        items = [
            player
            for player in items
            if needle in player["name"].lower() or needle in (player.get("club") or "").lower()
        ]

    total = len(items)
    if sort == "rating":
        # Urutkan setelah filter dan sebelum dipotong: peringkat di beranda
        # harus sama berapa pun `limit` yang diminta.
        items = sorted(
            items,
            key=lambda player: player.get("rating") or 0,
            reverse=(order == "desc"),
        )
    page = items[offset : offset + limit]
    return PlayersResponse(
        total=total,
        count=len(page),
        offset=offset,
        limit=limit,
        players=[PlayerOut(**player) for player in page],
    )


@router.get("/{player_id}", response_model=PlayerDetailOut, summary="Detail satu pemain")
def get_player(player_id: str) -> PlayerDetailOut:
    registry = get_registry()
    player = registry.find_player(player_id)
    if player is None:
        raise HTTPException(status_code=404, detail=f"Pemain '{player_id}' tidak ditemukan.")

    model = registry.model_for(player)
    value = model.value
    return PlayerDetailOut(
        **player,
        reliability=value.reliability if value else None,
        r2_test=round(value.r2_test, 3) if value else None,
        base_value_eur=round(value.base_value_eur) if value else None,
    )


def filter_from_query(**kwargs) -> PlayerFilter:
    """Bantu pengujian: ubah query string menjadi `PlayerFilter`."""
    return PlayerFilter(**kwargs)
