from enum import StrEnum


class Curriculum(StrEnum):
    SOMALILAND = "somaliland"
    SOMALIA_FEDERAL = "somalia_federal"


class FederalState(StrEnum):
    PUNTLAND = "puntland"
    BANAADIR = "banaadir"
    GALMUDUG = "galmudug"
    HIRSHABELLE = "hirshabelle"
    SOUTH_WEST = "south_west"
    JUBALAND = "jubaland"


class VerificationStatus(StrEnum):
    PENDING = "pending"
    VERIFIED = "verified"
    EXPIRED = "expired"


# Grade levels (1 - 12)
PRIMARY_GRADES = list(range(1, 9))      # Grade 1 - 8
SECONDARY_GRADES = list(range(9, 13))    # Grade 9 - 12 (Form 1 - 4)
ALL_GRADES = list(range(1, 13))
