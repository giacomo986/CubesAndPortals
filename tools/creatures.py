"""Every creature made of cubes: what makes its body, the model it becomes and how it is put on it (creature_cubes.py)."""
from creatures_beasts import BEASTS
from creatures_bosses import BOSSES
from creatures_monsters import MONSTERS
from creatures_ogre import OGRE
from creatures_platformer import PLATFORMER
from creatures_soldiers import SOLDIERS
from creatures_sposi import SPOSI
from creatures_undead import UNDEAD
from creatures_village import VILLAGE

CREATURES = {**VILLAGE, **UNDEAD, **SOLDIERS, **MONSTERS, **BEASTS, **BOSSES, **PLATFORMER, **OGRE, **SPOSI}
