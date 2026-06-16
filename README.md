# Paznicul Cristalelor 3D

Proiect Godot 3D pentru baremul de Grafica pe Calculator. Jocul este o mica misiune sci-fi: jucatorul exploreaza o arena 3D, colecteaza cristale, activeaza terminale, evita drone de patrula si ajunge in zona de extractie dupa deschiderea portii finale.

## Pornire

1. Deschide folderul in Godot 4.x.
2. Ruleaza scena principala configurata in `project.godot`: `res://scenes/main.tscn`.
3. In joc, apasa `ENTER` pentru start.

## Controale

- `WASD` - deplasare
- `Mouse` - privire
- `SPACE` - saritura
- `SHIFT` - sprint
- `E` - activeaza terminale
- `ESC` - elibereaza cursorul
- `Click stanga` - captureaza cursorul din nou
- `R` sau `ENTER` dupa final - restart

## Obiectiv

Colecteaza toate cristalele, activeaza cele 3 terminale si intra in zona `EXTRACTIE`. Primul terminal ridica podul energetic, iar toate terminalele active deschid poarta finala.

## Cerinte acoperite din barem

- Scena 3D utilizabila cu lumini, materiale si coliziuni.
- Model 3D propriu: `models/guardian_statue.obj`.
- Continut procedural: campul de obstacole este generat deterministic la rulare.
- Interactiune: miscare, mouse-look, terminale activabile si colectare cristale.
- Animatii: cristale plutitoare, terminale animate, pod/poarta cu tween, drone cu elice rotative.
- Fizica: `CharacterBody3D`, coliziuni, gravitatie, lazi `RigidBody3D`.
- AI/logica automata: dronele patruleaza si urmaresc jucatorul in raza de detectie.
- Interfata: meniu de start, HUD cu viata/obiective, prompturi si mesaje.
