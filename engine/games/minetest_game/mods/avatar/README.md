# Avatar editor

Open the Character tab in the inventory. Appearance is previewed before Apply; Reset restores the saved appearance. Original restores the upstream character texture. The custom editor independently colors skin, hair, shirt, and trousers, with three hair options. Player metadata stores validated palette indices per world, not arbitrary client-supplied texture names.

The six original 64x32 RGBA texture layers use the legacy shared-limb UV layout of the bundled character.b3d. They are new project assets; the upstream model and character.png retain their original license. No body geometry, armor, gameplay attributes or collision boxes are changed.

License for this mod and its new PNG layers: MIT (see LICENSE.txt). Visual compatibility still requires in-client verification.

## Cosmetic equipment

Craft four garments from wool and drag them into the matching slots in the Equipment tab. Equipment is stored in player inventory lists and is synchronized through the server. It overlays the saved base appearance and does not affect damage, collision or attributes. Equipped cosmetics are retained on death under the default bones mod, while unequipped items follow ordinary inventory rules. Remove a garment before replacing it. The cap and boots use new UV overlays; all garments are cosmetic, not armor.
