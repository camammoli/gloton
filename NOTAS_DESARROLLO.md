# Glotón — notas de desarrollo

## Historia
- 28/10/2026: escrito como vitrina de QB64-PE, hermano de VIBORITA2 (en `~/Programas/basic-ejemplos/`). Ese mismo día: susto de 7 a 11 s, y dificultad progresiva separada del nivel porque Carlos lo encontró «injugable sin práctica».
- 10/11/2026: repo propio en `~/Scripts/gloton` (pedido de Carlos), con `empaquetar.sh`, `LEEME.txt`, capturas y licencias. Compila desde el .bas y anda. Repo solo local: falta decidir si va a GitHub y si es público.

## Revisión del 10/11 (demostración: 2 partidas de 2 min, dificultad 1 y 6)
- Dificultad 1: 0 muertes y unas 450 pastillas en 2 min, con la barra por la mitad → un nivel dura unos 4–5 min.
- Dificultad 6: atrapado por ATAJO (13 s) y por SABUESO (87 s).
- Nota: no se jugó con teclado (sin forma de manejar la ventana); se revisó la demo, las capturas y el registro.

## Pendientes (para arreglar después)
- [ ] **Niveles largos:** 4–5 min por nivel. Achicar el laberinto o poner menos pastillas en los primeros niveles.
- [ ] **«NIVEL 1» encima de «¡LISTOS!»:** los dos carteles se pisan y tapan la casa de los enemigos. Separarlos o mostrarlos uno después del otro.
- [ ] **Título sin tilde:** la pantalla de título dice «GLOTON», la barra de arriba «GLOTÓN». Unificar (SUB Acentos).
- [ ] **Parecido visual con un juego comercial conocido** (círculo que come, enemigos en forma de fantasmita, pastillas grandes en las esquinas). Al publicar, no nombrar ese juego; evaluar cambiar la forma de los enemigos y del jugador para que tenga identidad propia.
- [ ] **Fuente fija** en `/usr/share/fonts/truetype/dejavu/`: en distros sin DejaVu cae en la letra básica. Evaluar incluir la fuente en el paquete (licencia libre) y buscarla al lado del ejecutable.
- [ ] **Decidir:** repo en GitHub (público o privado) y si se publica la descarga en mammoli.ar.
- [x] Paquete probado en un Ubuntu 22.04 limpio (Docker, 10/11): todas las librerías encontradas con libglu1-mesa instalada. Falta probarlo con ventana real en otra máquina.
- [x] Publicado en https://mammoli.ar/proyectos/gloton/ (10/11) con descarga.

## 20/12/2026 — v1.1.0, APT y repositorios públicos
- Pantalla «Acerca de» (A o F1 desde el título), versión en `CONST VERSION_JUEGO`.
- Records por usuario: variable `JUEGO_DATOS` (la define el lanzador del .deb); sin ella, al lado del ejecutable como siempre. Detectado porque el binario buscaba el .TOP junto al ejecutable (en /usr/lib no se puede escribir).
- Paquete `.deb` (`packaging/build-deb.sh`) y repositorio APT propio https://mammoli.ar/apt/ (ver ~/Scripts/apt-mammoli). Ícono nuevo, verde como el jugador del juego.
- Repos públicos camammoli/gloton en GitHub y Codeberg.
- Sigue pendiente la identidad visual propia frente al juego comercial parecido (ver pendientes de arriba); los niveles largos y los carteles superpuestos tampoco se tocaron.
