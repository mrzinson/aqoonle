from fastapi import APIRouter

from app.core.constants import ALL_GRADES, Curriculum, FederalState
from app.schemas.curriculum import CurriculumInfo, CurriculumsResponse, StateInfo

router = APIRouter(prefix="/curriculum", tags=["Curriculum"])


@router.get("", response_model=CurriculumsResponse)
async def get_curriculums():
    """
    Returns available educational curricula and their regional states for student onboarding.
    """
    somaliland = CurriculumInfo(
        id=Curriculum.SOMALILAND,
        name_so="Manhajka Somaliland",
        name_en="Somaliland Curriculum",
        description="Manhajka rasmiga ah ee Wasaaradda Waxbarashada iyo Sayniska Somaliland (Fasallada 1 - 12).",
        has_states=False,
        states=None,
        grades=ALL_GRADES,
    )

    somalia_federal = CurriculumInfo(
        id=Curriculum.SOMALIA_FEDERAL,
        name_so="Manhajka Dawladda Federaalka Soomaaliya",
        name_en="Federal Government of Somalia Curriculum",
        description="Manhajka midaysan ee Wasaaradda Waxbarashada, Hiddaha iyo Tacliinta Sare ee Soomaaliya.",
        has_states=True,
        states=[
            StateInfo(id=FederalState.BANAADIR, name_so="Gobolka Banaadir", name_en="Banadir Region"),
            StateInfo(id=FederalState.PUNTLAND, name_so="Dawlad Goboleedka Puntland", name_en="Puntland State"),
            StateInfo(id=FederalState.GALMUDUG, name_so="Dawlad Goboleedka Galmudug", name_en="Galmudug State"),
            StateInfo(id=FederalState.HIRSHABELLE, name_so="Dawlad Goboleedka Hirshabelle", name_en="Hirshabelle State"),
            StateInfo(id=FederalState.SOUTH_WEST, name_so="Dawlad Goboleedka Koonfur Galbeed", name_en="South West State"),
            StateInfo(id=FederalState.JUBALAND, name_so="Dawlad Goboleedka Jubaland", name_en="Jubaland State"),
        ],
        grades=ALL_GRADES,
    )

    return CurriculumsResponse(curriculums=[somaliland, somalia_federal])
