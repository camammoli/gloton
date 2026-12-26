# Gloton

> Repositorio espejado: [GitHub](https://github.com/camammoli/gloton) · [Codeberg](https://codeberg.org/camammoli/gloton). Se publica en los dos a la vez.

Juego de laberinto en el que hay que comer todas las pastillas sin que te atrapen los enemigos. Cada nivel tiene un laberinto distinto, generado al azar y simétrico, y la dificultad sube sola según cómo juegues.

![Gloton](docs/img/juego.png)

Laberinto: comé todas las pastillas sin que te atrapen. Juego original, hecho en BASIC con [QB64-PE](https://www.qb64phoenix.com/) (ventana de 1024×720, 32 bits, sonido sintetizado). Para **Linux de 64 bits** (el paquete está probado en Debian 12).

## Qué tiene
- **Un laberinto distinto en cada nivel** (el primero es siempre el mismo), sin callejones sin salida.
- **Cuatro enemigos con su propia forma de pensar**, todos con búsqueda en anchura (BFS): el *sabueso* (violeta) va derecho hacia vos; el *atajo* (rojo) va al próximo cruce para cortarte el paso; el *errante* (amarillo) da vueltas, pero te persigue si te huele cerca; el *guardián* (azul) cuida la zona donde quedan más pastillas. Ninguno caza todo el tiempo: cada tanto se distraen.
- **Dificultad que crece con el jugador:** al principio hay pocos enemigos y de los simples; pasar un nivel sin morir sube dos escalones, con una muerte uno, con dos o más ninguno. Al final puede haber hasta seis enemigos.
- **Pastillas grandes:** por unos segundos los enemigos se asustan, huyen y se los puede comer. Aparece una estrella de bonus.
- **Modo demostración:** en el título el juego juega solo.
- Sonido sintetizado, partículas, records por usuario.

## Cómo se juega
| Tecla | Acción |
|---|---|
| Flechas o WASD | mover |
| P | pausa |
| M | sonido sí/no |
| A o F1 | acerca de (desde el título) |
| ESC | volver al título / salir |
| Alt+Enter | pantalla completa |

| Título | Acerca de |
|---|---|
| ![Título](docs/img/titulo.png) | ![Acerca de](docs/img/acerca.png) |

## Instalar

### Con APT (recomendado: se actualiza solo)
Como administrador:

```
mkdir -p /etc/apt/keyrings
wget -O /etc/apt/keyrings/mammoli-apt.gpg https://mammoli.ar/apt/mammoli-apt.gpg
echo "deb [signed-by=/etc/apt/keyrings/mammoli-apt.gpg] https://mammoli.ar/apt stable main" > /etc/apt/sources.list.d/mammoli.list
apt update
apt install gloton
```

Después buscalo en el menú (categoría Juegos) o corré `/usr/games/gloton`.

### Con el .deb suelto
Bajá `gloton_<versión>_amd64.deb` desde las *Releases* y, con la ruta completa: `apt install /ruta/gloton_<versión>_amd64.deb`.

### Compilando desde el código
Hace falta [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe) 4.x y la fuente DejaVu Sans Bold (`fonts-dejavu-core`).

```
./compilar.sh            # genera ./GLOTON
./GLOTON                  # juega (los records quedan al lado del ejecutable)
packaging/build-deb.sh   # arma el .deb en dist/
```

Para probarlo sin abrir la ventana: `./GLOTON --captura prefijo [segundos] [dificultad] [semilla]`.

## Descarga alternativa (tar.gz, cualquier Linux de 64 bits)
`./empaquetar.sh` compila y arma `dist/gloton-linux-x86_64.tar.gz` (ejecutable, `LEEME.txt` y licencias de QB64-PE). También se baja de https://mammoli.ar/proyectos/gloton/.

## Records
Con el paquete instalado se guardan en `~/.local/share/gloton/GLOTON.TOP`, uno por usuario.

## Licencia y créditos
MIT, (c) 2026 Carlos Mammoli · MG Digital. El ejecutable incluye el runtime de QB64-PE (MIT y licencias de sus bibliotecas, ver `usr/share/doc/gloton/licencias-qb64pe/` en el paquete). Tipografía DejaVu Sans Bold (licencia libre de DejaVu/Bitstream Vera).

Notas y pendientes de desarrollo: `NOTAS_DESARROLLO.md`.

Más programas en https://mammoli.ar/apt/.
