"""GET /categories — catégories dynamiques + catégorie virtuelle `mix`."""
from __future__ import annotations

from fastapi import APIRouter, Depends

from ..dependencies import get_catalog
from ..schemas import CategoriesResponse, CategoryOut
from ..services.catalog import Catalog

router = APIRouter(tags=["catalogue"])


@router.get(
    "/categories",
    response_model=CategoriesResponse,
    response_model_exclude_none=True,
)
def categories(catalog: Catalog = Depends(get_catalog)) -> CategoriesResponse:
    items = [
        CategoryOut(
            id=category.id,
            name=category.name,
            icon=category.icon,
            points_base=category.points_base,
            class_count=category.class_count,
        )
        for category in catalog.list_categories()
    ]
    # `total_classes` compte les classes réelles, toutes catégories confondues.
    # La catégorie virtuelle `mix` est un sous-ensemble (easy/medium) et ne
    # doit donc pas servir de total : elle expose son propre `class_count`.
    return CategoriesResponse(
        categories=items,
        total_classes=len(catalog.class_info),
    )
