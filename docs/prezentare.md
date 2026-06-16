# Fisa de prezentare

## Concept

`Paznicul Cristalelor 3D` este un joc first-person 3D in care jucatorul reactiveaza o gradina tehnologica. Scena combina obiecte statice, obiecte fizice, asset propriu OBJ si elemente generate procedural.

## Elemente tehnice importante

- Managerul jocului (`scripts/main.gd`) construieste scena la rulare si pastreaza starea obiectivelor.
- Player-ul (`scripts/player.gd`) foloseste `CharacterBody3D`, gravitatie, saritura si raycast pentru interactiune.
- Cristalele (`scripts/crystal.gd`) sunt `Area3D` colectabile, animate procedural.
- Terminalele (`scripts/terminal.gd`) sunt `StaticBody3D` interactive, cu feedback vizual si animatie.
- Dronele (`scripts/enemy_drone.gd`) sunt NPC-uri simple care patruleaza, detecteaza jucatorul si il urmaresc.
- Lazile sunt `RigidBody3D`, astfel incat motorul fizic Godot simuleaza caderea si coliziunile.

## Justificare

Am ales o arena compacta pentru ca toate criteriile baremului sa fie vizibile rapid in timpul prezentarii: navigare, coliziuni, lumini/materiale, AI, animatii, UI si flux de joc complet.
