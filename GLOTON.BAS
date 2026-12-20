' GLOTON.BAS - Juego de laberinto: comerse todas las pastillas sin que te atrapen
' ------------------------------------------------------------------------------------------
' Hermano de VIBORITA2: la misma vitrina de QB64-PE (32 bits con transparencia, animacion
' suave, particulas, temblor, sonido sintetizado, fuentes TrueType, records), y ademas:
'   * Un laberinto distinto en cada nivel, generado al azar: "backtracking" con una pila en la
'     mitad izquierda, espejado para que quede simetrico, y despues sin callejones sin salida.
'   * Cuatro enemigos, cada uno con su forma de pensar, todos con busqueda en anchura (BFS):
'       SABUESO  (violeta)  va derecho hacia vos por el camino mas corto.
'       ATAJO    (rojo)     va al proximo cruce hacia donde estas yendo, para cortarte el paso.
'       ERRANTE  (amarillo) da vueltas al azar, pero si te huele cerca te persigue.
'       GUARDIAN (azul)     cuida la zona del laberinto donde quedan mas pastillas.
'     Ninguno caza todo el tiempo: cada tanto se distraen unos segundos (cada uno a su tiempo).
'   * Dificultad que crece con el jugador: al principio pocos enemigos y de los simples (ver
'     Plantel$); los mas vivos aparecen de a uno, y al final pueden ser hasta seis. Pasar un nivel
'     sin morir sube dos escalones; perder dos vidas o mas en un nivel no sube ninguno.
'   * Pastillas grandes: por unos segundos los enemigos se asustan, huyen y se los puede comer.
'   * Cada personaje tiene su velocidad: la logica corre en pasos fijos de 1/120 de segundo,
'     separada del dibujo, y avanza de casilla en casilla pero de forma continua.
'   * Modo demostracion: en el titulo juega solo. Busca la pastilla mas cercana por casillas
'     "seguras" (a las que llega antes que cualquier enemigo); si no hay ninguna, huye.
' Teclas: flechas o WASD, P pausa, M sonido, ESC vuelve al titulo / sale. Alt+Enter: pantalla completa.
' Para probarlo sin abrir la ventana: ./GLOTON --captura prefijo [segundos] [dificultad] [semilla] (ver SUB Captura)
' ------------------------------------------------------------------------------------------
OPTION _EXPLICIT
$RESIZE:STRETCH

' ===================== CONFIGURACION =====================
CONST ANCHO = 1024, ALTO = 720
CONST COLS = 41, FILAS = 25, CELDA = 24 ' laberinto de 41x25 casillas (tienen que ser impares)
CONST X0 = 20, Y0 = 96 ' esquina del laberinto en la pantalla
CONST VIDAS_INICIALES = 3, VIDA_EXTRA = 10000 ' puntos para ganar una vida (una sola vez)
CONST VEL_JUGADOR = 7.4, VEL_ENEMIGO = 6.8 ' casillas por segundo en el nivel 1
CONST SUBE_POR_NIVEL = .25, VEL_MAXIMA = 9.5
CONST VEL_ASUSTADO = 4.2, VEL_OJOS = 14, VEL_SALIENDO = 4
CONST SEGUNDOS_SUSTO = 11, SUSTO_MINIMO = 3 ' el susto dura menos en cada nivel
CONST SALIDA_CADA = 4 ' segundos entre que sale un enemigo de la casa y el siguiente
CONST CAZA = 16, DESCANSO = 5 ' cada enemigo caza 16 segundos y despues se distrae 5 (cada uno a su tiempo)
CONST SEGUNDOS_BONUS = 9, BONUS_1 = 70, BONUS_2 = 170 ' la estrella aparece al comer 70 y 170 pastillas
CONST SUBE_SIN_MORIR = 2, SUBE_CON_UNA = 1 ' escalones de dificultad al pasar un nivel (con 2 vidas perdidas o mas: 0)
CONST PAREDES_DE_MAS = 10 ' paredes que se abren de mas en cada nivel (abrir muchas mas lo complica: mas atajos
'                           para los enemigos y tramitos de pared sueltos; probado el 28/10 con 26)
CONST SEMILLA_PRIMERO = 8 ' el laberinto del nivel 1 es siempre el mismo (0 = tambien al azar)
CONST FUENTE = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
CONST ARCHIVO_RECORDS = "GLOTON.TOP"
CONST VERSION_JUEGO = "1.1.0"
' ==========================================================

CONST CX = COLS \ 2, CY = FILAS \ 2 ' centro del laberinto: ahi esta la casa de los enemigos
CONST NE = 5 ' hasta 6 enemigos (0 a 5); cuantos y cuales hay en cada nivel lo dice Plantel$
CONST EN_CASA = 0, SALIENDO = 1, CAZANDO = 2, ASUSTADO = 3, OJOS = 4 ' estados de cada enemigo
CONST LEJOS = 9999, MAXQ = COLS * FILAS, MAXP = 600, MAXT = 20, DOSPI = 6.2831853
CONST PASO_LOGICA = 1 / 120

DIM SHARED grilla(COLS - 1, FILAS - 1) AS INTEGER ' 0 libre, 1 pared, 2 puerta de la casa, 3 pared de la casa
DIM SHARED pild(COLS - 1, FILAS - 1) AS INTEGER ' 0 nada, 1 pastilla, 2 pastilla grande
DIM SHARED distJ(COLS - 1, FILAS - 1) AS INTEGER, distE(COLS - 1, FILAS - 1) AS INTEGER
DIM SHARED distT(COLS - 1, FILAS - 1) AS INTEGER, distP(COLS - 1, FILAS - 1) AS INTEGER
DIM SHARED primero(COLS - 1, FILAS - 1) AS INTEGER
DIM SHARED qx(MAXQ) AS INTEGER, qy(MAXQ) AS INTEGER
DIM SHARED fuenteX(15) AS INTEGER, fuenteY(15) AS INTEGER, nFuentes AS INTEGER
DIM SHARED jX AS INTEGER, jY AS INTEGER, jD AS INTEGER, jP AS SINGLE, jDeseo AS INTEGER, jMira AS INTEGER
DIM SHARED eX(NE) AS INTEGER, eY(NE) AS INTEGER, eD(NE) AS INTEGER, eP(NE) AS SINGLE
DIM SHARED eEst(NE) AS INTEGER, eSale(NE) AS DOUBLE, eTono(NE) AS SINGLE, eNombre(NE) AS STRING
DIM SHARED eTipo(NE) AS INTEGER, eColor(NE) AS SINGLE, ultimo AS INTEGER ' tipo y color de cada enemigo, y el ultimo que juega
DIM SHARED dific AS INTEGER, muertesNivel AS INTEGER, vistos AS INTEGER, descansoN AS SINGLE, avisoNuevo AS STRING
DIM SHARED otX AS INTEGER, otY AS INTEGER, tunelY AS INTEGER
DIM SHARED puntos AS LONG, nivel AS INTEGER, vidas AS INTEGER, vidaDada AS INTEGER
DIM SHARED restantes AS INTEGER, totalNivel AS INTEGER, comidasNivel AS INTEGER
DIM SHARED fase AS INTEGER, faseDesde AS DOUBLE, tJuego AS DOUBLE, terminado AS INTEGER, enDemo AS INTEGER
DIM SHARED sustoActivo AS INTEGER, sustoHasta AS DOUBLE, combo AS INTEGER
DIM SHARED bonusActivo AS INTEGER, bonusVence AS DOUBLE, velJ AS SINGLE, velE AS SINGLE, mascar AS INTEGER
DIM SHARED pX(MAXP) AS SINGLE, pY(MAXP) AS SINGLE, pVX(MAXP) AS SINGLE, pVY(MAXP) AS SINGLE
DIM SHARED pVida(MAXP) AS SINGLE, pTam(MAXP) AS SINGLE, pCol(MAXP) AS _UNSIGNED LONG
DIM SHARED tX(MAXT) AS SINGLE, tY(MAXT) AS SINGLE, tVida(MAXT) AS SINGLE, tTxt(MAXT) AS STRING
DIM SHARED tCol(MAXT) AS _UNSIGNED LONG
DIM SHARED sacudida AS SINGLE, destello AS SINGLE, ahora AS DOUBLE
DIM SHARED lienzo AS LONG, fondo AS LONG, tablero AS LONG, fGrande AS LONG, fMedia AS LONG, fChica AS LONG
DIM SHARED recNombre(1 TO 5) AS STRING, recPuntos(1 TO 5) AS LONG, rutaRecords AS STRING
DIM SHARED silencio AS INTEGER, nombre AS STRING, puesto AS INTEGER
DIM SHARED relojBase AS DOUBLE, relojAnterior AS DOUBLE, finDesde AS DOUBLE
DIM SHARED modoCaptura AS INTEGER, prefijo AS STRING, cuadros AS LONG, capturaFin AS SINGLE

modoCaptura = (COMMAND$(1) = "--captura")
IF modoCaptura THEN
    prefijo = COMMAND$(2): IF prefijo = "" THEN prefijo = "gloton"
    capturaFin = VAL(COMMAND$(3)): IF capturaFin <= 0 THEN capturaFin = 60
    _SCREENHIDE
END IF

SCREEN _NEWIMAGE(ANCHO, ALTO, 32)
_TITLE "Gloton - QB64"
lienzo = _NEWIMAGE(ANCHO, ALTO, 32)
fondo = _NEWIMAGE(ANCHO, ALTO, 32)
tablero = _NEWIMAGE(ANCHO, ALTO, 32)
fGrande = _LOADFONT(FUENTE, 72)
fMedia = _LOADFONT(FUENTE, 26)
fChica = _LOADFONT(FUENTE, 17)
IF fGrande <= 0 THEN fGrande = 16 ' si no esta la fuente, se usa la de siempre
IF fMedia <= 0 THEN fMedia = 16
IF fChica <= 0 THEN fChica = 16
' La tabla de DOS no tiene A ni O mayusculas con tilde: se las pone en dos lugares que no se usan
_MAPUNICODE &HC1 TO 159
_MAPUNICODE &HD3 TO 158

eNombre(0) = "SABUESO": eTono(0) = 285
eNombre(1) = "ATAJO": eTono(1) = 0
eNombre(2) = "ERRANTE": eTono(2) = 48
eNombre(3) = "GUARDIÁN": eTono(3) = 205 ' (nombres y colores van por tipo, no por enemigo)

rutaRecords = COMMAND$(0)
rutaRecords = LEFT$(rutaRecords, _INSTRREV(rutaRecords, "/")) + ARCHIVO_RECORDS
IF ENVIRON$("JUEGO_DATOS") <> "" THEN rutaRecords = ENVIRON$("JUEGO_DATOS") + ARCHIVO_RECORDS ' instalado por apt: los records van a la carpeta del usuario
CargarRecords
RANDOMIZE TIMER

DIM modo AS INTEGER ' 0 titulo (juega solo), 1 jugando, 2 pausa, 3 fin, 4 anotar record, 5 acerca de
DIM k AS LONG, dt AS SINGLE, antes AS DOUBLE, acum AS SINGLE

modo = 0: enDemo = -1: NuevaPartida
ahora = Reloj#: antes = ahora
DO
    ahora = Reloj#
    dt = ahora - antes: antes = ahora
    IF dt > .1 THEN dt = .1

    ' ---- Teclado ----
    DO
        k = _KEYHIT
        IF k <= 0 THEN EXIT DO
        SELECT CASE modo
            CASE 0
                IF k = 13 OR k = 32 THEN modo = 1: enDemo = 0: NuevaPartida: Sonido 3
                IF k = 27 THEN SYSTEM
                IF k = 77 OR k = 109 THEN silencio = NOT silencio
                IF k = 65 OR k = 97 OR k = 15104 THEN modo = 5: finDesde = ahora ' A o F1: acerca de
            CASE 5
                IF ahora - finDesde > .4 THEN modo = 0
            CASE 1
                SELECT CASE k
                    CASE 18432, 87, 119: jDeseo = 3 ' arriba
                    CASE 20480, 83, 115: jDeseo = 1 ' abajo
                    CASE 19200, 65, 97: jDeseo = 2 ' izquierda
                    CASE 19712, 68, 100: jDeseo = 0 ' derecha
                    CASE 80, 112: modo = 2
                    CASE 77, 109: silencio = NOT silencio
                    CASE 27: modo = 0: enDemo = -1: NuevaPartida
                END SELECT
            CASE 2
                IF k = 80 OR k = 112 OR k = 32 THEN modo = 1
                IF k = 27 THEN modo = 0: enDemo = -1: NuevaPartida
            CASE 3
                IF ahora - finDesde > 1 AND (k = 13 OR k = 32 OR k = 27) THEN modo = 0: enDemo = -1: NuevaPartida
            CASE 4
                IF k = 13 THEN
                    IF LTRIM$(nombre) = "" THEN nombre = "ANONIMO"
                    recNombre(puesto) = nombre: GuardarRecords: modo = 3: finDesde = ahora - 1
                ELSEIF k = 8 THEN
                    IF LEN(nombre) > 0 THEN nombre = LEFT$(nombre, LEN(nombre) - 1)
                ELSEIF k >= 32 AND k <= 126 AND LEN(nombre) < 12 THEN
                    nombre = nombre + UCASE$(CHR$(k))
                END IF
        END SELECT
    LOOP

    ' ---- Logica: pasos fijos de 1/120 s, aunque el dibujo vaya a otro ritmo ----
    IF modo = 0 OR modo = 1 THEN
        acum = acum + dt
        DO WHILE acum >= PASO_LOGICA
            acum = acum - PASO_LOGICA
            Logica
        LOOP
        IF terminado THEN
            IF modo = 0 THEN
                NuevaPartida
            ELSE
                modo = 3: finDesde = ahora
                puesto = PuestoRecord(puntos)
                IF puesto > 0 THEN InsertarRecord puesto: nombre = "": modo = 4
            END IF
        END IF
    END IF

    Actualizar dt
    Dibujar modo
    IF modoCaptura THEN Captura ELSE _LIMIT 60
LOOP

' ------------------------------------------------------------------------------------------

FUNCTION Reloj# ()
    ' TIMER vuelve a cero a medianoche: se acumula para que el juego no se trabe a las 00:00
    DIM t AS DOUBLE
    IF modoCaptura THEN Reloj# = cuadros / 60: EXIT FUNCTION ' reloj simulado: va tan rapido como pueda
    t = TIMER(.001)
    IF t < relojAnterior THEN relojBase = relojBase + 86400
    relojAnterior = t
    Reloj# = relojBase + t
END FUNCTION

SUB Captura
    ' Modo de prueba: ./GLOTON --captura prefijo [segundos] [dificultad inicial] [semilla del nivel 1]
    ' Corre la demostracion sin ventana y con reloj simulado (no espera al reloj de verdad),
    ' guarda fotos en prefijo-N.png y anota lo que pasa en prefijo.log. Despues termina.
    cuadros = cuadros + 1
    IF cuadros = 120 OR cuadros MOD INT(capturaFin * 15) = 0 THEN
        _SAVEIMAGE prefijo + "-" + LTRIM$(STR$(cuadros \ 60)) + ".png", lienzo
    END IF
    IF cuadros / 60 >= capturaFin THEN
        Anotar "fin: nivel" + STR$(nivel) + ", puntos" + STR$(puntos) + ", vidas" + STR$(vidas)
        SYSTEM
    END IF
END SUB

SUB Anotar (t AS STRING)
    DIM f AS INTEGER
    IF NOT modoCaptura THEN EXIT SUB
    f = FREEFILE
    OPEN prefijo + ".log" FOR APPEND AS #f
    PRINT #f, LTRIM$(STR$(INT(tJuego))) + "s " + t
    CLOSE #f
END SUB

SUB NuevaPartida
    DIM i AS INTEGER
    puntos = 0: nivel = 1: vidas = VIDAS_INICIALES: vidaDada = 0: terminado = 0
    dific = 1: muertesNivel = 0: vistos = 0
    IF modoCaptura AND VAL(COMMAND$(4)) > 0 THEN dific = VAL(COMMAND$(4)) ' para probar los niveles dificiles
    FOR i = 0 TO MAXP: pVida(i) = 0: NEXT
    FOR i = 0 TO MAXT: tVida(i) = 0: NEXT
    ArmarNivel
    ReiniciarPosiciones
END SUB

SUB SubirNivel
    Anotar "nivel" + STR$(nivel) + " completo, puntos" + STR$(puntos)
    nivel = nivel + 1
    SELECT CASE muertesNivel ' si lo pasa sin morir, el que sigue es bastante mas dificil
        CASE 0: dific = dific + SUBE_SIN_MORIR
        CASE 1: dific = dific + SUBE_CON_UNA
    END SELECT
    muertesNivel = 0
    ArmarNivel
    ReiniciarPosiciones
END SUB

SUB ReiniciarPosiciones
    ' Al empezar cada vida: el jugador abajo de la casa, un enemigo afuera y los demas adentro
    DIM i AS INTEGER, espera AS SINGLE
    jX = CX: jY = CY + 5: jD = -1: jP = 0: jDeseo = -1: jMira = 2
    eX(0) = CX: eY(0) = CY - 3: eEst(0) = CAZANDO
    espera = SALIDA_CADA - (dific - 1) * .4: IF espera < 1 THEN espera = 1
    FOR i = 1 TO ultimo
        IF i <= 3 THEN eX(i) = CX - 4 + 2 * i ELSE eX(i) = CX - 9 + 2 * i ' 3 lugares, y del 4 en adelante entre medio
        eY(i) = CY: eEst(i) = EN_CASA
        eSale(i) = tJuego + 2.8 + (i - 1) * espera
    NEXT
    FOR i = 0 TO ultimo: eD(i) = -1: eP(i) = 0: NEXT
    sustoActivo = 0: bonusActivo = 0
    fase = 0: faseDesde = tJuego
    CalcularDistJ
END SUB

SUB Logica
    ' fase: 0 "listos", 1 jugando, 2 te atraparon, 3 nivel completo, 4 juego terminado
    DIM i AS INTEGER
    tJuego = tJuego + PASO_LOGICA
    SELECT CASE fase
        CASE 0
            IF tJuego - faseDesde >= 1.8 THEN fase = 1
        CASE 1
            MoverJugador
            IF fase <> 1 THEN EXIT SUB
            FOR i = 0 TO ultimo: MoverEnemigo i: NEXT
            Choques
            IF sustoActivo AND tJuego > sustoHasta THEN
                sustoActivo = 0
                FOR i = 0 TO ultimo
                    IF eEst(i) = ASUSTADO THEN eEst(i) = CAZANDO
                NEXT
            END IF
            IF bonusActivo AND tJuego > bonusVence THEN bonusActivo = 0
        CASE 2
            IF tJuego - faseDesde > 2 THEN
                IF vidas > 0 THEN
                    ReiniciarPosiciones
                ELSE
                    fase = 4: terminado = -1
                    Anotar "fin del juego en el nivel" + STR$(nivel) + ", puntos" + STR$(puntos)
                END IF
            END IF
        CASE 3
            IF tJuego - faseDesde > 2.2 THEN SubirNivel
    END SELECT
END SUB

' --------------------------------------- Laberinto -----------------------------------------
FUNCTION Vec% (d AS INTEGER, eje AS INTEGER)
    ' Direcciones: 0 derecha, 1 abajo, 2 izquierda, 3 arriba (-1 = quieto)
    IF eje = 0 THEN Vec% = (d = 0) * -1 + (d = 2) ELSE Vec% = (d = 1) * -1 + (d = 3)
END FUNCTION

FUNCTION Envolver% (x AS INTEGER)
    ' El tunel: lo que sale por un costado entra por el otro
    Envolver% = (x + COLS) MOD COLS
END FUNCTION

FUNCTION Pasa% (x AS INTEGER, y AS INTEGER, permiso AS INTEGER)
    ' permiso: 0 jugador, 1 enemigo, 2 enemigo que entra o sale de la casa (cruza la puerta)
    IF y < 0 OR y >= FILAS THEN EXIT FUNCTION
    SELECT CASE grilla(Envolver%(x), y)
        CASE 0: Pasa% = -1
        CASE 2: IF permiso = 2 THEN Pasa% = -1
    END SELECT
END FUNCTION

FUNCTION PasaD% (x AS INTEGER, y AS INTEGER, d AS INTEGER, permiso AS INTEGER)
    IF d < 0 THEN EXIT FUNCTION
    PasaD% = Pasa%(x + Vec%(d, 0), y + Vec%(d, 1), permiso)
END FUNCTION

FUNCTION Salidas% (x AS INTEGER, y AS INTEGER)
    DIM d AS INTEGER, n AS INTEGER
    FOR d = 0 TO 3
        IF PasaD%(x, y, d, 0) THEN n = n + 1
    NEXT
    Salidas% = n
END FUNCTION

FUNCTION EnCasa% (x AS INTEGER, y AS INTEGER)
    EnCasa% = (x >= CX - 2 AND x <= CX + 2 AND y >= CY - 1 AND y <= CY + 1)
END FUNCTION

FUNCTION EsPared% (x AS INTEGER, y AS INTEGER)
    EsPared% = (grilla(x, y) = 1 OR grilla(x, y) = 3)
END FUNCTION

FUNCTION EsCelda% (x AS INTEGER, y AS INTEGER)
    ' Casillas de la mitad izquierda donde trabaja el generador (coordenadas impares)
    EsCelda% = (x >= 1 AND x <= CX - 1 AND y >= 1 AND y <= FILAS - 2)
END FUNCTION

SUB Abrir (x AS INTEGER, y AS INTEGER)
    ' Se saca la pared y tambien su reflejo, para que el laberinto siga simetrico
    grilla(x, y) = 0: grilla(COLS - 1 - x, y) = 0
END SUB

FUNCTION Abrible% (x AS INTEGER, y AS INTEGER, d AS INTEGER)
    ' Pared comun (no borde ni casa) con un pasillo del otro lado, mirando en la direccion d
    DIM bx AS INTEGER, by AS INTEGER
    IF x < 1 OR y < 1 OR x > COLS - 2 OR y > FILAS - 2 THEN EXIT FUNCTION
    IF grilla(x, y) <> 1 THEN EXIT FUNCTION
    bx = x + Vec%(d, 0): by = y + Vec%(d, 1)
    IF grilla(bx, by) <> 0 OR EnCasa%(bx, by) THEN EXIT FUNCTION
    Abrible% = -1
END FUNCTION

SUB GenerarLaberinto
    DIM x AS INTEGER, y AS INTEGER, d AS INTEGER, n AS INTEGER, tope AS INTEGER, intentos AS INTEGER
    DIM pilaX(MAXQ) AS INTEGER, pilaY(MAXQ) AS INTEGER, opc(3) AS INTEGER, semilla AS LONG

    ' El primero, siempre igual (para aprender); despues se vuelve al azar de la hora
    semilla = SEMILLA_PRIMERO
    IF modoCaptura AND VAL(COMMAND$(5)) > 0 THEN semilla = VAL(COMMAND$(5)) ' para elegir la semilla
    IF nivel = 1 AND semilla > 0 THEN RANDOMIZE USING semilla

    ' 1) Todo pared. Laberinto en la mitad izquierda con backtracking: desde la casilla de arriba
    '    de la pila se salta a una vecina sin visitar (de a dos, para que quede pared en el medio);
    '    si no hay ninguna, se saca de la pila y se vuelve atras.
    FOR x = 0 TO COLS - 1: FOR y = 0 TO FILAS - 1: grilla(x, y) = 1: NEXT: NEXT
    grilla(1, 1) = 0: pilaX(0) = 1: pilaY(0) = 1: tope = 1
    DO WHILE tope > 0
        x = pilaX(tope - 1): y = pilaY(tope - 1): n = 0
        FOR d = 0 TO 3
            IF EsCelda%(x + 2 * Vec%(d, 0), y + 2 * Vec%(d, 1)) THEN
                IF grilla(x + 2 * Vec%(d, 0), y + 2 * Vec%(d, 1)) = 1 THEN opc(n) = d: n = n + 1
            END IF
        NEXT
        IF n = 0 THEN
            tope = tope - 1
        ELSE
            d = opc(INT(RND * n))
            grilla(x + Vec%(d, 0), y + Vec%(d, 1)) = 0
            x = x + 2 * Vec%(d, 0): y = y + 2 * Vec%(d, 1): grilla(x, y) = 0
            pilaX(tope) = x: pilaY(tope) = y: tope = tope + 1
        END IF
    LOOP

    ' 2) Espejo: la mitad derecha es copia de la izquierda
    FOR x = 0 TO CX - 1: FOR y = 0 TO FILAS - 1: grilla(COLS - 1 - x, y) = grilla(x, y): NEXT: NEXT

    ' 3) La casa de los enemigos con un pasillo alrededor, la fila donde arranca el jugador y el tunel
    FOR x = CX - 4 TO CX + 4: FOR y = CY - 3 TO CY + 3: grilla(x, y) = 0: NEXT: NEXT
    FOR x = CX - 3 TO CX + 3: grilla(x, CY - 2) = 3: grilla(x, CY + 2) = 3: NEXT
    FOR y = CY - 2 TO CY + 2: grilla(CX - 3, y) = 3: grilla(CX + 3, y) = 3: NEXT
    grilla(CX, CY - 2) = 2
    FOR x = CX - 3 TO CX + 3: grilla(x, CY + 5) = 0: NEXT
    tunelY = CY + 1 - (CY + 1) MOD 2 + 1 ' una fila impar cerca del medio
    grilla(0, tunelY) = 0: grilla(COLS - 1, tunelY) = 0

    ' 4) Sin callejones sin salida: a cada punta se le abre una de sus paredes (al azar)
    FOR x = 1 TO CX - 1 STEP 2
        FOR y = 1 TO FILAS - 2 STEP 2
            IF grilla(x, y) = 0 AND NOT EnCasa%(x, y) THEN
                IF Salidas%(x, y) <= 1 THEN
                    n = 0
                    FOR d = 0 TO 3
                        IF Abrible%(x + Vec%(d, 0), y + Vec%(d, 1), d) THEN opc(n) = d: n = n + 1
                    NEXT
                    IF n > 0 THEN d = opc(INT(RND * n)): Abrir x + Vec%(d, 0), y + Vec%(d, 1)
                END IF
            END IF
        NEXT
    NEXT

    ' 5) Unas cuantas paredes de mas, para que haya mas de un camino a cada lado
    n = 0
    DO WHILE n < PAREDES_DE_MAS AND intentos < 500
        intentos = intentos + 1
        x = 1 + INT(RND * CX): y = 1 + INT(RND * (FILAS - 2))
        IF (x + y) MOD 2 = 1 THEN ' pared entre dos casillas: una coordenada par y la otra impar
            IF x MOD 2 = 0 THEN d = 0 ELSE d = 1
            IF Abrible%(x, y, d) AND Abrible%(x, y, d + 2) THEN Abrir x, y: n = n + 1
        END IF
    LOOP

    ' 6) Que se pueda llegar a todos lados: mientras quede una zona aislada, se le abre una pared
    DO WHILE UnirZona%
    LOOP
    IF nivel = 1 AND semilla > 0 THEN RANDOMIZE TIMER ' el resto del juego, al azar
END SUB

FUNCTION UnirZona%
    ' Busca una pared con un lado al que se llega desde la salida y el otro al que no, y la abre
    DIM x AS INTEGER, y AS INTEGER, d AS INTEGER
    Desde CX, CY + 5: BFS distP(), 0
    FOR x = 1 TO COLS - 2
        FOR y = 1 TO FILAS - 2
            FOR d = 0 TO 1
                IF Abrible%(x, y, d) AND Abrible%(x, y, d + 2) THEN
                    IF (distP(x + Vec%(d, 0), y + Vec%(d, 1)) = LEJOS) <> (distP(x - Vec%(d, 0), y - Vec%(d, 1)) = LEJOS) THEN
                        Abrir x, y: UnirZona% = -1: EXIT FUNCTION
                    END IF
                END IF
            NEXT
        NEXT
    NEXT
END FUNCTION

SUB ArmarNivel
    DIM x AS INTEGER, y AS INTEGER, v AS SINGLE
    v = VEL_JUGADOR + (dific - 1) * SUBE_POR_NIVEL: IF v > VEL_MAXIMA THEN v = VEL_MAXIMA
    velJ = v
    v = VEL_ENEMIGO + (dific - 1) * SUBE_POR_NIVEL: IF v > VEL_MAXIMA - .4 THEN v = VEL_MAXIMA - .4
    velE = v
    ElegirEnemigos
    GenerarLaberinto
    ' Pastillas en todas las casillas a las que llega el jugador, menos donde arranca
    Desde CX, CY + 5: BFS distP(), 0
    restantes = 0: comidasNivel = 0
    FOR x = 0 TO COLS - 1
        FOR y = 0 TO FILAS - 1
            pild(x, y) = 0
            IF distP(x, y) < LEJOS AND NOT (x = CX AND y = CY + 5) THEN pild(x, y) = 1: restantes = restantes + 1
        NEXT
    NEXT
    pild(1, 3) = 2: pild(COLS - 2, 3) = 2: pild(1, FILAS - 4) = 2: pild(COLS - 2, FILAS - 4) = 2 ' las grandes
    totalNivel = restantes
    DibujarFondo
END SUB

' ----------------------------------------- BFS ---------------------------------------------
FUNCTION Plantel$ (d AS INTEGER)
    ' Que enemigos hay segun la dificultad, uno por letra: 0 SABUESO, 1 ATAJO, 2 ERRANTE, 3 GUARDIAN.
    ' Primero solo los simples (el que persigue derecho y el que da vueltas), despues aparece
    ' ATAJO, despues GUARDIAN, y al final mas enemigos y de los mas vivos (hasta 6, ver NE).
    SELECT CASE d
        CASE 1: Plantel$ = "02"
        CASE 2: Plantel$ = "002"
        CASE 3: Plantel$ = "0022"
        CASE 4: Plantel$ = "0012"
        CASE 5: Plantel$ = "0123"
        CASE 6: Plantel$ = "01123"
        CASE 7: Plantel$ = "011233"
        CASE ELSE: Plantel$ = "001133"
    END SELECT
END FUNCTION

SUB ElegirEnemigos
    ' Arma el plantel del nivel. Los repetidos tienen un color un poco corrido para distinguirlos.
    ' Si aparece un tipo que todavia no se vio en la partida, se avisa al empezar el nivel.
    DIM pl AS STRING, i AS INTEGER, k AS INTEGER, copia AS INTEGER
    pl = Plantel$(dific): ultimo = LEN(pl) - 1: avisoNuevo = ""
    FOR i = 0 TO ultimo
        eTipo(i) = VAL(MID$(pl, i + 1, 1))
        copia = 0
        FOR k = 0 TO i - 1
            IF eTipo(k) = eTipo(i) THEN copia = copia + 1
        NEXT
        eColor(i) = eTono(eTipo(i)) + copia * 22
        IF (vistos AND 2 ^ eTipo(i)) = 0 THEN
            vistos = vistos OR 2 ^ eTipo(i)
            IF nivel > 1 THEN
                IF avisoNuevo = "" THEN avisoNuevo = "Aparece " ELSE avisoNuevo = avisoNuevo + " y "
                avisoNuevo = avisoNuevo + eNombre(eTipo(i)) + ": " + Que$(eTipo(i))
            END IF
        END IF
    NEXT
    ' al principio se distraen mas seguido (8 s en la dificultad 1, 5 s desde la 4)
    descansoN = DESCANSO + 4 - dific: IF descansoN < DESCANSO THEN descansoN = DESCANSO
    Anotar "nivel" + STR$(nivel) + ", dificultad" + STR$(dific) + ", enemigos " + pl
END SUB

SUB Desde (x AS INTEGER, y AS INTEGER)
    fuenteX(0) = x: fuenteY(0) = y: nFuentes = 1
END SUB

SUB BFS (dist() AS INTEGER, permiso AS INTEGER)
    ' Busqueda en anchura desde todas las fuentes a la vez: en dist() queda cuantos pasos hay
    ' desde la fuente mas cercana hasta cada casilla (LEJOS si no se puede llegar)
    DIM ini AS INTEGER, fin AS INTEGER, d AS INTEGER, x AS INTEGER, y AS INTEGER, i AS INTEGER
    FOR x = 0 TO COLS - 1: FOR y = 0 TO FILAS - 1: dist(x, y) = LEJOS: NEXT: NEXT
    FOR i = 0 TO nFuentes - 1
        x = fuenteX(i): y = fuenteY(i)
        IF dist(x, y) = LEJOS THEN dist(x, y) = 0: qx(fin) = x: qy(fin) = y: fin = fin + 1
    NEXT
    DO WHILE ini < fin
        FOR d = 0 TO 3
            x = Envolver%(qx(ini) + Vec%(d, 0)): y = qy(ini) + Vec%(d, 1)
            IF Pasa%(x, y, permiso) THEN
                IF dist(x, y) = LEJOS THEN dist(x, y) = dist(qx(ini), qy(ini)) + 1: qx(fin) = x: qy(fin) = y: fin = fin + 1
            END IF
        NEXT
        ini = ini + 1
    LOOP
END SUB

SUB CalcularDistJ
    Desde jX, jY: BFS distJ(), 1
END SUB

' --------------------------------------- Jugador -------------------------------------------
SUB MoverJugador
    IF enDemo THEN
        IF jD < 0 THEN Piloto ELSE Esquivar
    END IF
    IF jD < 0 THEN
        IF NOT PasaD%(jX, jY, jDeseo, 0) THEN EXIT SUB
        jD = jDeseo: jP = 0
    ELSEIF jDeseo >= 0 AND jDeseo = (jD + 2) MOD 4 AND jP > 0 THEN
        ' Media vuelta en cualquier momento: la casilla a la que iba pasa a ser la de partida
        jX = Envolver%(jX + Vec%(jD, 0)): jY = jY + Vec%(jD, 1)
        jD = jDeseo: jP = 1 - jP
    END IF
    jP = jP + velJ * PASO_LOGICA
    DO WHILE jP >= 1
        jP = jP - 1
        jX = Envolver%(jX + Vec%(jD, 0)): jY = jY + Vec%(jD, 1)
        LlegaJugador
        IF fase <> 1 THEN EXIT SUB
        IF enDemo THEN Piloto
        ' La tecla queda "apretada": si se pidio doblar antes del cruce, dobla al llegar
        IF PasaD%(jX, jY, jDeseo, 0) THEN jD = jDeseo
        IF NOT PasaD%(jX, jY, jD, 0) THEN jP = 0: jD = -1: EXIT DO
    LOOP
    IF jD >= 0 THEN jMira = jD
END SUB

SUB LlegaJugador
    DIM p AS INTEGER, x AS SINGLE, y AS SINGLE
    x = CentroX!(jX): y = CentroY!(jY)
    p = pild(jX, jY)
    IF p > 0 THEN
        pild(jX, jY) = 0: BorrarPastilla jX, jY: restantes = restantes - 1: comidasNivel = comidasNivel + 1
        IF p = 1 THEN
            Sumar 10: Sonido 1
            Explosion x, y, 2, _RGB32(255, 225, 190), 60
        ELSE
            Sumar 50: Asustar: Sonido 2
            Explosion x, y, 30, _RGB32(255, 240, 200), 180
            sacudida = 3
        END IF
        IF comidasNivel = BONUS_1 OR comidasNivel = BONUS_2 THEN bonusActivo = -1: bonusVence = tJuego + SEGUNDOS_BONUS
        IF restantes = 0 THEN fase = 3: faseDesde = tJuego: bonusActivo = 0: Sonido 3
    END IF
    IF bonusActivo AND jX = CX AND jY = CY + 5 THEN
        bonusActivo = 0
        Sumar 500 * nivel
        Explosion x, y, 60, _RGB32(255, 210, 40), 240
        Flotante x, y, "+" + LTRIM$(STR$(500 * nivel)) + "!", _RGB32(255, 215, 0)
        sacudida = 4: Sonido 7
    END IF
    CalcularDistJ
END SUB

SUB Sumar (p AS LONG)
    puntos = puntos + p
    IF NOT vidaDada AND puntos >= VIDA_EXTRA THEN
        vidaDada = -1: vidas = vidas + 1
        Flotante JugadorPX!, JugadorPY! - 20, "+1 VIDA", _RGB32(150, 255, 120)
        Sonido 6
    END IF
END SUB

SUB Asustar
    DIM i AS INTEGER, dur AS SINGLE
    dur = SEGUNDOS_SUSTO - (dific - 1) * .8: IF dur < SUSTO_MINIMO THEN dur = SUSTO_MINIMO
    sustoActivo = -1: sustoHasta = tJuego + dur: combo = 0
    FOR i = 0 TO ultimo
        IF eEst(i) = CAZANDO THEN
            eEst(i) = ASUSTADO
            IF eD(i) >= 0 AND eP(i) > 0 THEN ' del susto dan media vuelta
                eX(i) = Envolver%(eX(i) + Vec%(eD(i), 0)): eY(i) = eY(i) + Vec%(eD(i), 1)
                eD(i) = (eD(i) + 2) MOD 4: eP(i) = 1 - eP(i)
            END IF
        END IF
    NEXT
END SUB

FUNCTION DifX! (d AS SINGLE)
    ' Diferencia horizontal teniendo en cuenta el tunel (el camino corto puede ser por el costado)
    IF d > COLS / 2 THEN d = d - COLS ELSE IF d < -COLS / 2 THEN d = d + COLS
    DifX! = d
END FUNCTION

FUNCTION EnemigoX! (i AS INTEGER)
    EnemigoX! = eX(i) + Vec%(eD(i), 0) * eP(i)
END FUNCTION

FUNCTION EnemigoY! (i AS INTEGER)
    EnemigoY! = eY(i) + Vec%(eD(i), 1) * eP(i)
END FUNCTION

FUNCTION JugadorPX!
    JugadorPX! = CentroX!(jX + Vec%(jD, 0) * jP)
END FUNCTION

FUNCTION JugadorPY!
    JugadorPY! = CentroY!(jY + Vec%(jD, 1) * jP)
END FUNCTION

SUB Choques
    DIM i AS INTEGER, px AS SINGLE, py AS SINGLE, ddx AS SINGLE, ddy AS SINGLE, pts AS LONG
    px = jX + Vec%(jD, 0) * jP: py = jY + Vec%(jD, 1) * jP
    FOR i = 0 TO ultimo
        IF eEst(i) = CAZANDO OR eEst(i) = ASUSTADO THEN
            ddx = DifX!(EnemigoX!(i) - px): ddy = EnemigoY!(i) - py
            IF ddx * ddx + ddy * ddy < .5 THEN
                IF eEst(i) = ASUSTADO THEN
                    eEst(i) = OJOS: combo = combo + 1: pts = 100 * 2 ^ combo
                    Sumar pts
                    Explosion CentroX!(EnemigoX!(i)), CentroY!(EnemigoY!(i)), 45, _RGB32(150, 150, 255), 220
                    Flotante CentroX!(EnemigoX!(i)), CentroY!(EnemigoY!(i)), LTRIM$(STR$(pts)), _RGB32(160, 220, 255)
                    sacudida = 6: Sonido 5
                ELSE
                    Morir i: EXIT SUB
                END IF
            END IF
        END IF
    NEXT
END SUB

SUB Morir (quien AS INTEGER)
    DIM r AS INTEGER, g AS INTEGER, b AS INTEGER
    fase = 2: faseDesde = tJuego: vidas = vidas - 1: bonusActivo = 0
    muertesNivel = muertesNivel + 1: avisoNuevo = ""
    Explosion JugadorPX!, JugadorPY!, 70, _RGB32(150, 240, 70), 230
    sacudida = 14: destello = .4
    Sonido 4
    Anotar "atrapado por " + eNombre(eTipo(quien)) + " en el nivel" + STR$(nivel) + " (quedaban" + STR$(restantes) + ")"
END SUB

' ---------------------------------- Piloto automatico --------------------------------------
FUNCTION Peligroso% (i AS INTEGER)
    SELECT CASE eEst(i)
        CASE CAZANDO, SALIENDO: Peligroso% = -1
        CASE ASUSTADO: Peligroso% = (sustoHasta - tJuego < 1.2) ' esta por despertarse
    END SELECT
END FUNCTION

SUB Piloto
    ' 1) BFS desde todos los enemigos peligrosos a la vez: en distE queda a cuantos pasos esta
    '    el enemigo mas cercano de cada casilla.
    ' 2) BFS desde el jugador, pero solo por casillas "seguras": a las que llega con ventaja.
    '    primero() recuerda para que lado hay que salir para llegar a cada una.
    ' 3) Va hacia lo mejor que encontro; si no hay nada seguro, se aleja lo mas posible.
    DIM i AS INTEGER, d AS INTEGER, x AS INTEGER, y AS INTEGER, nx AS INTEGER, ny AS INTEGER
    DIM ini AS INTEGER, fin AS INTEGER, k AS INTEGER
    DIM comun AS INTEGER, grande AS INTEGER, presa AS INTEGER, elegido AS INTEGER, mejorP AS SINGLE, p AS SINGLE
    DIM lugar(3) AS INTEGER, amplio AS INTEGER
    nFuentes = 0
    FOR i = 0 TO ultimo
        IF Peligroso%(i) THEN
            fuenteX(nFuentes) = eX(i): fuenteY(nFuentes) = eY(i): nFuentes = nFuentes + 1
            IF eD(i) >= 0 THEN
                fuenteX(nFuentes) = Envolver%(eX(i) + Vec%(eD(i), 0)): fuenteY(nFuentes) = eY(i) + Vec%(eD(i), 1)
                nFuentes = nFuentes + 1
            END IF
        END IF
    NEXT
    BFS distE(), 2

    FOR x = 0 TO COLS - 1: FOR y = 0 TO FILAS - 1: distP(x, y) = LEJOS: NEXT: NEXT
    distP(jX, jY) = 0: qx(0) = jX: qy(0) = jY: fin = 1
    comun = -1: grande = -1: presa = -1
    DO WHILE ini < fin
        x = qx(ini): y = qy(ini): k = distP(x, y)
        IF k > 0 THEN
            IF pild(x, y) = 1 AND comun < 0 THEN comun = primero(x, y)
            IF pild(x, y) = 2 AND grande < 0 THEN grande = primero(x, y)
            IF bonusActivo AND x = CX AND y = CY + 5 AND presa < 0 THEN presa = primero(x, y)
            IF sustoActivo AND presa < 0 AND k <= 12 THEN
                FOR i = 0 TO ultimo
                    IF eEst(i) = ASUSTADO AND eX(i) = x AND eY(i) = y AND sustoHasta - tJuego > k / velJ + .6 THEN presa = primero(x, y)
                NEXT
            END IF
        END IF
        FOR d = 0 TO 3
            nx = Envolver%(x + Vec%(d, 0)): ny = y + Vec%(d, 1)
            IF Pasa%(nx, ny, 0) THEN
                IF distP(nx, ny) = LEJOS AND distE(nx, ny) > k + 2 THEN
                    distP(nx, ny) = k + 1
                    IF k = 0 THEN primero(nx, ny) = d ELSE primero(nx, ny) = primero(x, y)
                    lugar(primero(nx, ny)) = lugar(primero(nx, ny)) + 1 ' casillas seguras por cada salida
                    qx(fin) = nx: qy(fin) = ny: fin = fin + 1
                END IF
            END IF
        NEXT
        ini = ini + 1
    LOOP

    elegido = -1
    IF presa >= 0 THEN
        elegido = presa
    ELSEIF grande >= 0 AND (distE(jX, jY) <= 7 OR comun < 0) THEN ' la grande, cuando hace falta
        elegido = grande
    ELSEIF comun >= 0 THEN
        elegido = comun
    END IF
    ' No meterse en un rincon: si por ese lado queda poco lugar seguro y por otro hay mucho, ir por el otro
    amplio = 0
    FOR d = 1 TO 3
        IF lugar(d) > lugar(amplio) THEN amplio = d
    NEXT
    IF lugar(amplio) >= 8 THEN
        IF elegido < 0 THEN
            elegido = amplio
        ELSEIF lugar(elegido) < 8 AND presa < 0 THEN
            elegido = amplio
        END IF
    END IF
    IF elegido < 0 THEN
        mejorP = -1
        FOR d = 0 TO 3
            IF PasaD%(jX, jY, d, 0) THEN
                p = distE(Envolver%(jX + Vec%(d, 0)), jY + Vec%(d, 1)) + RND
                IF p > mejorP THEN mejorP = p: elegido = d
            END IF
        NEXT
    END IF
    jDeseo = elegido
END SUB

SUB Esquivar
    ' Entre casilla y casilla: si un enemigo peligroso viene de frente y esta encima, media vuelta
    DIM i AS INTEGER, px AS SINGLE, py AS SINGLE, ddx AS SINGLE, ddy AS SINGLE
    px = jX + Vec%(jD, 0) * jP: py = jY + Vec%(jD, 1) * jP
    FOR i = 0 TO ultimo
        IF Peligroso%(i) THEN
            ddx = DifX!(EnemigoX!(i) - px): ddy = EnemigoY!(i) - py
            IF ddx * ddx + ddy * ddy < 2.6 AND ddx * Vec%(jD, 0) + ddy * Vec%(jD, 1) > 0 THEN
                jDeseo = (jD + 2) MOD 4: EXIT SUB
            END IF
        END IF
    NEXT
END SUB

' --------------------------------------- Enemigos ------------------------------------------
SUB MoverEnemigo (i AS INTEGER)
    DIM v AS SINGLE
    SELECT CASE eEst(i)
        CASE EN_CASA
            IF tJuego >= eSale(i) THEN eEst(i) = SALIENDO: eD(i) = -1: eP(i) = 0
            EXIT SUB
        CASE SALIENDO: v = VEL_SALIENDO
        CASE CAZANDO: v = velE
        CASE ASUSTADO: v = VEL_ASUSTADO
        CASE OJOS: v = VEL_OJOS
    END SELECT
    IF eD(i) < 0 THEN eD(i) = ElegirDir%(i): IF eD(i) < 0 THEN EXIT SUB
    eP(i) = eP(i) + v * PASO_LOGICA
    DO WHILE eP(i) >= 1
        eP(i) = eP(i) - 1
        eX(i) = Envolver%(eX(i) + Vec%(eD(i), 0)): eY(i) = eY(i) + Vec%(eD(i), 1)
        IF eEst(i) = SALIENDO AND eX(i) = CX AND eY(i) = CY - 3 THEN eEst(i) = CAZANDO
        IF eEst(i) = OJOS AND eX(i) = CX AND eY(i) = CY THEN eEst(i) = SALIENDO ' revive y vuelve a salir
        eD(i) = ElegirDir%(i)
        IF eD(i) < 0 THEN eP(i) = 0: EXIT DO
    LOOP
END SUB

FUNCTION ElegirDir% (i AS INTEGER)
    ' Se decide en cada casilla. Los que cazan o huyen no pueden dar media vuelta.
    DIM d AS INTEGER, permiso AS INTEGER, atras AS INTEGER, mejor AS INTEGER, azar AS INTEGER
    DIM nx AS INTEGER, ny AS INTEGER, puntaje AS SINGLE, mejorP AS SINGLE
    IF eEst(i) = SALIENDO OR eEst(i) = OJOS THEN permiso = 2 ELSE permiso = 1
    atras = -1
    IF eD(i) >= 0 AND permiso = 1 THEN atras = (eD(i) + 2) MOD 4
    SELECT CASE eEst(i)
        CASE SALIENDO: otX = CX: otY = CY - 3
        CASE OJOS: otX = CX: otY = CY
        CASE CAZANDO: azar = NOT Objetivo%(i)
    END SELECT
    IF eEst(i) <> ASUSTADO AND NOT azar THEN Desde otX, otY: BFS distT(), permiso
    mejor = -1: mejorP = -1E+09
    FOR d = 0 TO 3
        IF d <> atras AND PasaD%(eX(i), eY(i), d, permiso) THEN
            nx = Envolver%(eX(i) + Vec%(d, 0)): ny = eY(i) + Vec%(d, 1)
            IF eEst(i) = ASUSTADO THEN
                puntaje = distJ(nx, ny) + RND * 4 ' huye, pero con algo de torpeza
            ELSEIF azar THEN
                puntaje = RND
            ELSE
                puntaje = -distT(nx, ny) + RND * .1
            END IF
            IF puntaje > mejorP THEN mejorP = puntaje: mejor = d
        END IF
    NEXT
    IF mejor < 0 AND atras >= 0 THEN
        IF PasaD%(eX(i), eY(i), atras, permiso) THEN mejor = atras ' no le queda otra
    END IF
    ElegirDir% = mejor
END FUNCTION

FUNCTION Objetivo% (i AS INTEGER)
    ' Adonde quiere ir cada enemigo cuando caza (deja el destino en otX, otY).
    ' Devuelve 0 si en este momento anda al azar.
    DIM d AS INTEGER, k AS INTEGER, tx AS INTEGER, ty AS INTEGER
    Objetivo% = -1: otX = jX: otY = jY
    IF (tJuego + i * 5) - INT((tJuego + i * 5) / (CAZA + descansoN)) * (CAZA + descansoN) >= CAZA THEN
        Objetivo% = 0: EXIT FUNCTION ' se distrajo un rato
    END IF
    SELECT CASE eTipo(i)
        CASE 0 ' SABUESO: derecho al jugador
        CASE 1 ' ATAJO: al proximo cruce en la direccion del jugador (si esta muy cerca, va directo)
            IF ABS(eX(i) - jX) + ABS(eY(i) - jY) <= 3 THEN EXIT FUNCTION
            d = jD: IF d < 0 THEN d = jDeseo
            IF d < 0 THEN EXIT FUNCTION
            tx = jX: ty = jY
            FOR k = 1 TO 8
                IF NOT PasaD%(tx, ty, d, 0) THEN EXIT FOR
                tx = Envolver%(tx + Vec%(d, 0)): ty = ty + Vec%(d, 1)
                IF Salidas%(tx, ty) >= 3 THEN EXIT FOR
            NEXT
            otX = tx: otY = ty
        CASE 2 ' ERRANTE: al azar, salvo que el jugador este a menos de 9 pasos
            IF distJ(eX(i), eY(i)) > 8 THEN Objetivo% = 0
        CASE 3 ' GUARDIAN
            ZonaGuardian
    END SELECT
END FUNCTION

FUNCTION Cuarto% (x AS INTEGER, y AS INTEGER)
    DIM q AS INTEGER
    IF x > CX THEN q = 1
    IF y > CY THEN q = q + 2
    Cuarto% = q
END FUNCTION

SUB ZonaGuardian
    ' Busca el cuarto del laberinto con mas pastillas y apunta al centro de esas pastillas.
    ' Si el jugador se mete en ese cuarto, lo persigue (otX, otY ya apuntan al jugador).
    DIM cuenta(3) AS INTEGER, sumaX(3) AS LONG, sumaY(3) AS LONG, q AS INTEGER, mejor AS INTEGER
    DIM x AS INTEGER, y AS INTEGER, mx AS SINGLE, my AS SINGLE, dm AS SINGLE, dd AS SINGLE
    FOR x = 0 TO COLS - 1
        FOR y = 0 TO FILAS - 1
            IF pild(x, y) > 0 THEN q = Cuarto%(x, y): cuenta(q) = cuenta(q) + 1: sumaX(q) = sumaX(q) + x: sumaY(q) = sumaY(q) + y
        NEXT
    NEXT
    FOR q = 1 TO 3
        IF cuenta(q) > cuenta(mejor) THEN mejor = q
    NEXT
    IF cuenta(mejor) = 0 OR Cuarto%(jX, jY) = mejor THEN EXIT SUB
    mx = sumaX(mejor) / cuenta(mejor): my = sumaY(mejor) / cuenta(mejor)
    dm = 1E+09
    FOR x = 0 TO COLS - 1
        FOR y = 0 TO FILAS - 1
            IF distJ(x, y) < LEJOS THEN
                dd = ABS(x - mx) + ABS(y - my)
                IF dd < dm THEN dm = dd: otX = x: otY = y
            END IF
        NEXT
    NEXT
END SUB

' --------------------------------------- Efectos -------------------------------------------
SUB Explosion (x AS SINGLE, y AS SINGLE, n AS INTEGER, col AS _UNSIGNED LONG, vel AS SINGLE)
    DIM i AS INTEGER, j AS INTEGER, a AS SINGLE, v AS SINGLE
    FOR j = 1 TO n
        FOR i = 0 TO MAXP
            IF pVida(i) <= 0 THEN EXIT FOR
        NEXT
        IF i > MAXP THEN EXIT SUB
        a = RND * DOSPI: v = vel * (.3 + RND * .7)
        pX(i) = x: pY(i) = y: pVX(i) = COS(a) * v: pVY(i) = SIN(a) * v - 40
        pVida(i) = .6 + RND * .6: pTam(i) = 2 + RND * 3: pCol(i) = col
    NEXT
END SUB

SUB Flotante (x AS SINGLE, y AS SINGLE, t AS STRING, col AS _UNSIGNED LONG)
    DIM i AS INTEGER
    FOR i = 0 TO MAXT
        IF tVida(i) <= 0 THEN tX(i) = x: tY(i) = y: tTxt(i) = t: tVida(i) = 1: tCol(i) = col: EXIT SUB
    NEXT
END SUB

SUB Actualizar (dt AS SINGLE)
    DIM i AS INTEGER
    FOR i = 0 TO MAXP
        IF pVida(i) > 0 THEN
            pX(i) = pX(i) + pVX(i) * dt: pY(i) = pY(i) + pVY(i) * dt
            pVY(i) = pVY(i) + 260 * dt ' gravedad
            pVX(i) = pVX(i) * (1 - 1.5 * dt)
            pVida(i) = pVida(i) - dt
        END IF
    NEXT
    FOR i = 0 TO MAXT
        IF tVida(i) > 0 THEN tY(i) = tY(i) - 45 * dt: tVida(i) = tVida(i) - dt * .9
    NEXT
    sacudida = sacudida * (1 - 6 * dt): IF sacudida < .3 THEN sacudida = 0
    destello = destello - dt * 1.5: IF destello < 0 THEN destello = 0
END SUB

SUB Sonido (tipo AS INTEGER)
    IF silencio OR enDemo OR modoCaptura THEN EXIT SUB ' la demostracion juega callada
    IF _SNDRAWLEN > .25 THEN EXIT SUB ' no amontonar sonidos atrasados
    SELECT CASE tipo
        CASE 1 ' pastilla: dos tonos que se alternan
            mascar = NOT mascar
            IF mascar THEN Tono 260, 480, .045, .16, 0 ELSE Tono 480, 260, .045, .16, 0
        CASE 2: Tono 180, 900, .25, .22, 0 ' pastilla grande
        CASE 3: Tono 392, 392, .07, .18, 0: Tono 523, 523, .07, .18, 0: Tono 659, 659, .07, .18, 0: Tono 784, 784, .16, .18, 0
        CASE 4: Tono 700, 70, .9, .25, 0: Tono 0, 0, .25, .22, -1 ' atrapado: caida y ruido
        CASE 5: Tono 300, 1600, .18, .22, 0 ' enemigo comido
        CASE 6: Tono 523, 523, .08, .18, 0: Tono 784, 784, .08, .18, 0: Tono 1047, 1047, .2, .18, 0 ' vida extra
        CASE 7: Tono 660, 660, .06, .2, 0: Tono 880, 880, .06, .2, 0: Tono 1320, 1320, .12, .2, 0 ' estrella
    END SELECT
END SUB

SUB Tono (f1 AS SINGLE, f2 AS SINGLE, dur AS SINGLE, vol AS SINGLE, ruido AS INTEGER)
    ' Onda medio cuadrada (sonido "de computadora vieja") con barrido de frecuencia y caida de volumen
    DIM n AS LONG, k AS LONG, f AS SINGLE, ang AS SINGLE, a AS SINGLE, s AS SINGLE, tasa AS LONG
    tasa = _SNDRATE: n = dur * tasa
    FOR k = 0 TO n - 1
        f = f1 + (f2 - f1) * k / n
        ang = ang + DOSPI * f / tasa
        a = vol * (1 - k / n)
        IF ruido THEN
            s = a * (RND * 2 - 1)
        ELSE
            s = a * (.6 * SGN(SIN(ang)) + .4 * SIN(ang))
        END IF
        _SNDRAW s
    NEXT
END SUB

' --------------------------------------- Dibujo --------------------------------------------
FUNCTION CentroX! (c AS SINGLE)
    CentroX! = X0 + c * CELDA + CELDA / 2
END FUNCTION

FUNCTION CentroY! (c AS SINGLE)
    CentroY! = Y0 + c * CELDA + CELDA / 2
END FUNCTION

FUNCTION HSV~& (h AS SINGLE, s AS SINGLE, v AS SINGLE)
    ' Color por tono (0-360), saturacion y brillo (0-1)
    DIM c AS SINGLE, x AS SINGLE, m AS SINGLE, r AS SINGLE, g AS SINGLE, b AS SINGLE, hh AS SINGLE
    hh = h - INT(h / 360) * 360
    c = v * s: x = c * (1 - ABS((hh / 60) - 2 * INT((hh / 60) / 2) - 1)): m = v - c
    SELECT CASE INT(hh / 60)
        CASE 0: r = c: g = x
        CASE 1: r = x: g = c
        CASE 2: g = c: b = x
        CASE 3: g = x: b = c
        CASE 4: r = x: b = c
        CASE ELSE: r = c: b = x
    END SELECT
    HSV~& = _RGB32((r + m) * 255, (g + m) * 255, (b + m) * 255)
END FUNCTION

SUB Disco (x AS SINGLE, y AS SINGLE, r AS SINGLE, col AS _UNSIGNED LONG)
    DIM yy AS INTEGER, w AS SINGLE
    FOR yy = -INT(r) TO INT(r)
        w = r * r - yy * yy
        IF w >= 0 THEN w = SQR(w): LINE (x - w, y + yy)-(x + w, y + yy), col
    NEXT
END SUB

SUB Abanico (x AS SINGLE, y AS SINGLE, r AS SINGLE, onda AS SINGLE, picos AS INTEGER, giro AS SINGLE, a1 AS SINGLE, a2 AS SINGLE, col AS _UNSIGNED LONG)
    ' Circulo hecho con rayos desde el centro: permite dejar una "boca" (de a1 a a2) y ondular el
    ' borde (onda = cuanto, picos = cuantas ondas). Solo con colores opacos: los rayos se pisan.
    DIM a AS SINGLE, rr AS SINGLE, paso AS SINGLE
    IF r < .5 THEN EXIT SUB
    paso = .8 / (r * (1 + onda))
    a = a1
    DO WHILE a <= a2
        rr = r * (1 + onda * SIN(picos * a + giro))
        LINE (x, y)-(x + COS(a) * rr, y + SIN(a) * rr), col
        a = a + paso
    LOOP
END SUB

SUB Brillo (x AS SINGLE, y AS SINGLE, r AS SINGLE, rr AS INTEGER, gg AS INTEGER, bb AS INTEGER, intensidad AS SINGLE)
    ' Halo: discos transparentes superpuestos, cada vez mas chicos
    DIM i AS INTEGER
    FOR i = 6 TO 1 STEP -1
        Disco x, y, r * i / 6, _RGBA32(rr, gg, bb, 14 * intensidad)
    NEXT
END SUB

SUB Tubo (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE, w AS SINGLE, col AS _UNSIGNED LONG)
    ' Tramo recto (horizontal o vertical) de pared, de grosor 2*w
    DIM a1 AS SINGLE, b1 AS SINGLE, a2 AS SINGLE, b2 AS SINGLE
    IF x1 < x2 THEN a1 = x1: a2 = x2 ELSE a1 = x2: a2 = x1
    IF y1 < y2 THEN b1 = y1: b2 = y2 ELSE b1 = y2: b2 = y1
    LINE (a1 - w, b1 - w)-(a2 + w, b2 + w), col, BF
END SUB

FUNCTION Ac$ (s AS STRING)
    ' El texto del programa esta en UTF-8; QB64 dibuja con la tabla de caracteres de DOS (437)
    DIM t AS STRING, i AS INTEGER, c AS INTEGER, c2 AS INTEGER
    i = 1
    DO WHILE i <= LEN(s)
        c = ASC(s, i)
        IF c = 195 AND i < LEN(s) THEN
            c2 = ASC(s, i + 1): i = i + 1
            SELECT CASE c2
                CASE 161: t = t + CHR$(160) ' a
                CASE 169: t = t + CHR$(130) ' e
                CASE 173: t = t + CHR$(161) ' i
                CASE 179: t = t + CHR$(162) ' o
                CASE 186: t = t + CHR$(163) ' u
                CASE 177: t = t + CHR$(164) ' n
                CASE 145: t = t + CHR$(165) ' N
                CASE 137: t = t + CHR$(144) ' E
                CASE 129: t = t + CHR$(159) ' A (con _MAPUNICODE)
                CASE 147: t = t + CHR$(158) ' O (con _MAPUNICODE)
                CASE ELSE: t = t + "?"
            END SELECT
        ELSEIF c = 194 AND i < LEN(s) THEN
            c2 = ASC(s, i + 1): i = i + 1
            SELECT CASE c2
                CASE 161: t = t + CHR$(173) ' signo de apertura de exclamacion
                CASE 191: t = t + CHR$(168) ' signo de apertura de pregunta
                CASE 183: t = t + CHR$(250) ' punto medio
                CASE ELSE: t = t + "?"
            END SELECT
        ELSE
            t = t + CHR$(c)
        END IF
        i = i + 1
    LOOP
    Ac$ = t
END FUNCTION

SUB Texto (x AS SINGLE, y AS SINGLE, t AS STRING, f AS LONG, col AS _UNSIGNED LONG, centrado AS INTEGER)
    DIM s AS STRING, xx AS SINGLE
    s = Ac$(t)
    _FONT f
    COLOR _RGBA32(0, 0, 0, _ALPHA32(col) * .7), 0
    IF centrado THEN xx = (ANCHO - _PRINTWIDTH(s)) / 2 ELSE xx = x
    _PRINTSTRING (xx + 2, y + 2), s ' sombra
    Acentos xx + 2, y + 2, s, _RGBA32(0, 0, 0, _ALPHA32(col) * .7)
    COLOR col, 0
    _PRINTSTRING (xx, y), s
    Acentos xx, y, s, col
END SUB

SUB Acentos (x AS SINGLE, y AS SINGLE, s AS STRING, col AS _UNSIGNED LONG)
    ' QB64 recorta lo que sobresale por arriba de las mayusculas: la tilde de E, A y O se dibuja aparte
    DIM i AS INTEGER, c AS INTEGER, h AS SINGLE, ax AS SINGLE, k AS SINGLE
    h = _FONTHEIGHT
    FOR i = 1 TO LEN(s)
        c = ASC(s, i)
        IF c = 144 OR c = 158 OR c = 159 THEN
            ax = x + _PRINTWIDTH(LEFT$(s, i - 1)) + _PRINTWIDTH(CHR$(c)) / 2
            FOR k = 0 TO h * .07 STEP .5
                LINE (ax - h * .06 + k, y + h * .16)-(ax + h * .04 + k, y + h * .02), col
            NEXT
        END IF
    NEXT
END SUB

FUNCTION AnchoTexto! (t AS STRING, f AS LONG)
    _FONT f
    AnchoTexto! = _PRINTWIDTH(Ac$(t))
END FUNCTION

SUB DibujarFondo
    ' Se dibuja una sola vez por nivel en una imagen aparte y despues se copia en cada cuadro.
    ' Las paredes son "tubos de neon": tres pasadas, de la mas ancha y oscura a la mas fina y clara.
    DIM x AS INTEGER, y AS INTEGER, px AS SINGLE, py AS SINGLE, matiz AS SINGLE, capa AS INTEGER
    DIM grosor AS SINGLE, col AS _UNSIGNED LONG
    _DEST fondo
    FOR y = 0 TO ALTO - 1
        LINE (0, y)-(ANCHO - 1, y), _RGB32(6 + 8 * y / ALTO, 6 + 6 * y / ALTO, 18 + 22 * y / ALTO)
    NEXT
    matiz = 200 + (nivel - 1) * 47 ' cada nivel con su color
    FOR capa = 0 TO 2
        SELECT CASE capa
            CASE 0: grosor = 6: col = HSV~&(matiz, .8, .3)
            CASE 1: grosor = 3.5: col = HSV~&(matiz, .75, .65)
            CASE 2: grosor = 1: col = HSV~&(matiz, .3, 1)
        END SELECT
        FOR x = 0 TO COLS - 1
            FOR y = 0 TO FILAS - 1
                IF EsPared%(x, y) THEN
                    px = CentroX!(x): py = CentroY!(y)
                    Tubo px, py, px, py, grosor, col
                    IF x < COLS - 1 THEN IF EsPared%(x + 1, y) THEN Tubo px, py, px + CELDA, py, grosor, col
                    IF y < FILAS - 1 THEN IF EsPared%(x, y + 1) THEN Tubo px, py, px, py + CELDA, grosor, col
                END IF
            NEXT
        NEXT
    NEXT
    px = CentroX!(CX): py = CentroY!(CY - 2) ' puerta de la casa
    LINE (px - CELDA / 2, py - 2)-(px + CELDA / 2, py + 2), _RGB32(255, 140, 200), BF
    ' El tablero es el fondo con las pastillas chicas encima: al comer una se tapa con el pedazo de
    ' fondo que le corresponde, y asi no hay que dibujar cientos de pastillas en cada cuadro
    _PUTIMAGE , fondo, tablero
    _DEST tablero
    FOR x = 0 TO COLS - 1
        FOR y = 0 TO FILAS - 1
            IF pild(x, y) = 1 THEN Disco CentroX!(x), CentroY!(y), 2.6, _RGB32(255, 225, 190)
        NEXT
    NEXT
    _DEST lienzo
END SUB

SUB BorrarPastilla (x AS INTEGER, y AS INTEGER)
    DIM px AS INTEGER, py AS INTEGER
    px = X0 + x * CELDA: py = Y0 + y * CELDA
    _PUTIMAGE (px, py)-(px + CELDA - 1, py + CELDA - 1), fondo, tablero, (px, py)-(px + CELDA - 1, py + CELDA - 1)
END SUB

SUB DibujarPastillas
    DIM x AS INTEGER, y AS INTEGER, px AS SINGLE, py AS SINGLE, p AS SINGLE, quedan AS SINGLE
    ' (las chicas estan dibujadas en el tablero: aca van solo las que se mueven)
    p = 1 + .2 * SIN(ahora * 6)
    FOR x = 0 TO COLS - 1
        FOR y = 0 TO FILAS - 1
            IF pild(x, y) = 2 THEN
                px = CentroX!(x): py = CentroY!(y)
                Brillo px, py, CELDA * 1.3 * p, 255, 230, 200, 1.2
                Disco px, py, 7 * p, _RGB32(255, 235, 210)
            END IF
        NEXT
    NEXT
    IF bonusActivo THEN ' estrella que gira, con un reloj alrededor que se va acabando
        px = CentroX!(CX): py = CentroY!(CY + 5)
        quedan = (bonusVence - tJuego) / SEGUNDOS_BONUS
        Brillo px, py, CELDA * 2, 255, 210, 40, 1.4
        Abanico px, py, CELDA * .38, .45, 5, ahora * 3, 0, DOSPI, _RGB32(255, 205, 30)
        Disco px, py, CELDA * .14, _RGB32(255, 250, 200)
        IF quedan > 0 THEN CIRCLE (px, py), CELDA * .8, _RGB32(255, 230, 120), 0, DOSPI * quedan
    END IF
END SUB

SUB DibujarJugador
    DIM x AS SINGLE, y AS SINGLE, r AS SINGLE, ang AS SINGLE, boca AS SINGLE, t AS SINGLE, lado AS SINGLE
    DIM ox AS SINGLE, oy AS SINGLE
    IF fase = 4 THEN EXIT SUB
    x = JugadorPX!: y = JugadorPY!
    r = CELDA * .46
    ang = jMira * DOSPI / 4
    IF fase = 2 THEN ' atrapado: se achica girando
        t = (tJuego - faseDesde) / 1.3: IF t >= 1 THEN EXIT SUB
        r = r * (1 - t): ang = ang + t * 14: boca = .2 + t * 1.2
    ELSEIF jD >= 0 AND fase = 1 THEN
        boca = .05 + .5 * ABS(SIN(tJuego * 13))
    ELSE
        boca = .3
    END IF
    Brillo x, y, r * 2.2, 140, 255, 90, .7
    Abanico x, y, r + 2, 0, 0, 0, ang + boca, ang + DOSPI - boca, _RGB32(15, 45, 10)
    Abanico x, y, r, 0, 0, 0, ang + boca, ang + DOSPI - boca, _RGB32(150, 240, 70)
    Disco x + COS(ang + 3.9) * r * .45, y + SIN(ang + 3.9) * r * .45, r * .22, _RGB32(205, 255, 150) ' brillo
    IF r > 5 THEN ' ojo, siempre del lado de arriba
        IF jMira = 2 THEN lado = 1 ELSE lado = -1
        ox = x + COS(ang + lado * DOSPI / 4) * r * .5 + COS(ang) * r * .12
        oy = y + SIN(ang + lado * DOSPI / 4) * r * .5 + SIN(ang) * r * .12
        Disco ox, oy, 3.2, _RGB32(255, 255, 255)
        Disco ox + COS(ang) * 1.2, oy + SIN(ang) * 1.2, 1.8, _RGB32(0, 0, 0)
    END IF
END SUB

SUB DibujarEnemigo (i AS INTEGER)
    DIM x AS SINGLE, y AS SINGLE, r AS SINGLE, col AS _UNSIGNED LONG, oscuro AS _UNSIGNED LONG
    DIM mx AS SINGLE, my AS SINGLE, m AS SINGLE, quedan AS SINGLE, k AS INTEGER
    IF fase = 3 OR fase = 4 THEN EXIT SUB
    x = CentroX!(EnemigoX!(i)): y = CentroY!(EnemigoY!(i))
    IF eEst(i) = EN_CASA THEN y = y + SIN(ahora * 5 + i * 2) * 3
    r = CELDA * .44
    ' hacia donde miran: al jugador si lo buscan, si no hacia donde van
    IF eEst(i) = CAZANDO OR eEst(i) = EN_CASA THEN
        mx = JugadorPX! - x: my = JugadorPY! - y
    ELSE
        mx = Vec%(eD(i), 0): my = Vec%(eD(i), 1)
    END IF
    m = SQR(mx * mx + my * my): IF m > 0 THEN mx = mx / m: my = my / m

    IF eEst(i) <> OJOS THEN
        IF eEst(i) = ASUSTADO THEN
            quedan = sustoHasta - tJuego
            col = _RGB32(115, 115, 225): oscuro = _RGB32(20, 20, 60)
            IF quedan < 2 AND INT(quedan * 6) MOD 2 = 0 THEN col = _RGB32(235, 235, 255) ' avisa que se termina
            x = x + (RND - .5) * 2 ' tiembla
        ELSE
            col = HSV~&(eColor(i), .7, 1): oscuro = HSV~&(eColor(i), .8, .25)
            Brillo x, y, r * 2.2, _RED32(col), _GREEN32(col), _BLUE32(col), .6
        END IF
        Abanico x, y, r + 2, .09, 7, ahora * 9 + i, 0, DOSPI, oscuro
        Abanico x, y, r, .09, 7, ahora * 9 + i, 0, DOSPI, col
        Disco x - r * .3, y - r * .4, r * .25, _RGBA32(255, 255, 255, 70)
    END IF

    IF eEst(i) = ASUSTADO THEN ' ojitos chicos y boca temblorosa
        Disco x - 4, y - 3, 2, oscuro: Disco x + 4, y - 3, 2, oscuro
        FOR k = -3 TO 2
            LINE (x + k * 2.5, y + 5 + (k MOD 2) * 2)-(x + (k + 1) * 2.5, y + 5 - (k MOD 2) * 2), oscuro
        NEXT
    ELSE
        FOR k = -1 TO 1 STEP 2
            Disco x + k * 5, y - 2, 4.5, _RGB32(255, 255, 255)
            Disco x + k * 5 + mx * 2, y - 2 + my * 2, 2.3, _RGB32(10, 10, 30)
        NEXT
        IF eEst(i) = CAZANDO THEN ' cejas de enojado
            LINE (x - 9, y - 10)-(x - 2, y - 7), oscuro
            LINE (x + 9, y - 10)-(x + 2, y - 7), oscuro
        END IF
    END IF
END SUB

SUB DibujarEfectos
    DIM i AS INTEGER, al AS SINGLE
    FOR i = 0 TO MAXP
        IF pVida(i) > 0 THEN
            al = pVida(i): IF al > 1 THEN al = 1
            Disco pX(i), pY(i), pTam(i), _RGBA32(_RED32(pCol(i)), _GREEN32(pCol(i)), _BLUE32(pCol(i)), 255 * al)
        END IF
    NEXT
    FOR i = 0 TO MAXT
        IF tVida(i) > 0 THEN
            Texto tX(i) - 20, tY(i) - 14, tTxt(i), fMedia, _RGBA32(_RED32(tCol(i)), _GREEN32(tCol(i)), _BLUE32(tCol(i)), 255 * tVida(i)), 0
        END IF
    NEXT
END SUB

SUB DibujarHUD
    DIM i AS INTEGER, c AS STRING, x AS SINGLE
    c = "GLOTÓN": x = X0 + 4
    FOR i = 1 TO 6 ' cada letra con su color, que va cambiando
        Texto x, 24, MID$(c, i - (i > 5), 1 - (i = 5)), fMedia, HSV~&(ahora * 90 + i * 25, .7, 1), 0
        x = x + _PRINTWIDTH(MID$(Ac$(c), i, 1))
    NEXT
    Texto 200, 28, "Puntos " + LTRIM$(STR$(puntos)), fChica, _RGB32(255, 255, 255), 0
    Texto 380, 28, "Nivel " + LTRIM$(STR$(nivel)), fChica, _RGB32(160, 220, 255), 0
    Texto 490, 28, "Récord " + LTRIM$(STR$(recPuntos(1))), fChica, _RGB32(255, 215, 90), 0
    IF silencio THEN Texto 660, 28, "(sin sonido)", fChica, _RGB32(150, 150, 150), 0
    FOR i = 1 TO vidas
        IF i > 6 THEN EXIT FOR
        Abanico 790 + i * 30, 38, 10, 0, 0, 0, .5, DOSPI - .5, _RGB32(150, 240, 70)
    NEXT
    ' barra de pastillas comidas en el nivel
    LINE (200, 60)-(200 + 560, 65), _RGB32(40, 45, 70), BF
    IF totalNivel > 0 THEN LINE (200, 60)-(200 + 560 * (totalNivel - restantes) / totalNivel, 65), HSV~&(200 + (nivel - 1) * 47, .6, .95), BF
END SUB

SUB Cartel (alturaCartel AS INTEGER)
    ' (BASIC no distingue mayusculas: un parametro "alto" taparia la constante ALTO)
    LINE (0, ALTO / 2 - alturaCartel / 2)-(ANCHO, ALTO / 2 + alturaCartel / 2), _RGBA32(0, 0, 0, 175), BF
END SUB

SUB Leyenda (y AS SINGLE, a AS INTEGER, b AS INTEGER)
    ' Una linea del titulo con dos enemigos: dibujito, nombre en su color y que hace
    DIM t(1) AS STRING, w AS SINGLE, x AS SINGLE, k AS INTEGER, i AS INTEGER
    DIM SEP AS STRING
    SEP = "      "
    t(0) = Que$(a): t(1) = Que$(b)
    w = 24 + AnchoTexto!(eNombre(a) + " " + t(0) + SEP, fChica) + 24 + AnchoTexto!(eNombre(b) + " " + t(1), fChica)
    x = (ANCHO - w) / 2
    FOR k = 0 TO 1
        IF k = 0 THEN i = a ELSE i = b
        Abanico x + 9, y + 10, 9, .09, 7, ahora * 9 + i, 0, DOSPI, HSV~&(eTono(i), .7, 1)
        x = x + 24
        Texto x, y, eNombre(i), fChica, HSV~&(eTono(i), .55, 1), 0
        x = x + AnchoTexto!(eNombre(i) + " ", fChica)
        Texto x, y, t(k) + SEP, fChica, _RGB32(220, 220, 220), 0
        x = x + AnchoTexto!(t(k) + SEP, fChica)
    NEXT
END SUB

FUNCTION Que$ (i AS INTEGER)
    SELECT CASE i
        CASE 0: Que$ = "te persigue"
        CASE 1: Que$ = "te corta el paso"
        CASE 2: Que$ = "da vueltas"
        CASE 3: Que$ = "cuida las pastillas"
    END SELECT
END FUNCTION

SUB Dibujar (modo AS INTEGER)
    DIM i AS INTEGER, ox2 AS SINGLE, oy2 AS SINGLE, t AS SINGLE
    _DEST lienzo
    _DONTBLEND lienzo ' copia directa, sin mezclar transparencias: mas rapido
    _PUTIMAGE , tablero, lienzo
    _BLEND lienzo
    _PRINTMODE _KEEPBACKGROUND
    DibujarPastillas
    FOR i = 0 TO ultimo: DibujarEnemigo i: NEXT
    DibujarJugador
    ' Las bocas del tunel: lo que sale del laberinto queda tapado por el fondo
    _PUTIMAGE (0, Y0)-(X0 - 1, Y0 + FILAS * CELDA), fondo, lienzo, (0, Y0)-(X0 - 1, Y0 + FILAS * CELDA)
    _PUTIMAGE (X0 + COLS * CELDA, Y0)-(ANCHO - 1, Y0 + FILAS * CELDA), fondo, lienzo, (X0 + COLS * CELDA, Y0)-(ANCHO - 1, Y0 + FILAS * CELDA)
    IF fase = 3 THEN ' nivel completo: el laberinto titila
        IF INT((tJuego - faseDesde) * 5) MOD 2 = 0 THEN LINE (X0, Y0)-(X0 + COLS * CELDA, Y0 + FILAS * CELDA), _RGBA32(255, 255, 255, 45), BF
    END IF
    DibujarEfectos
    DibujarHUD

    SELECT CASE modo
        CASE 0
            IF NOT (modoCaptura AND ahora > 2.5) THEN ' (las fotos de prueba muestran el juego sin el cartel)
                Cartel 430
                Texto 0, ALTO / 2 - 200, "GLOTÓN", fGrande, HSV~&(ahora * 60, .6, 1), -1
                Texto 0, ALTO / 2 - 112, "ENTER para jugar   ·   ESC para salir", fMedia, _RGB32(255, 255, 255), -1
                Texto 0, ALTO / 2 - 74, "Flechas o WASD · P pausa · M sonido · A acerca de · Alt+Enter pantalla completa", fChica, _RGB32(180, 200, 230), -1
                Leyenda ALTO / 2 - 40, 0, 1
                Leyenda ALTO / 2 - 14, 2, 3
                Texto 0, ALTO / 2 + 22, "MEJORES PUNTAJES", fChica, _RGB32(255, 215, 90), -1
                FOR i = 1 TO 5
                    IF recPuntos(i) > 0 THEN
                        Texto 0, ALTO / 2 + 24 + i * 24, LTRIM$(STR$(i)) + ". " + recNombre(i) + "  " + LTRIM$(STR$(recPuntos(i))), fChica, _RGB32(230, 230, 230), -1
                    ELSEIF i = 1 THEN
                        Texto 0, ALTO / 2 + 48, "(todavía ninguno: sé el primero)", fChica, _RGB32(150, 150, 150), -1
                    END IF
                NEXT
                Texto 0, ALTO / 2 + 182, "Mientras tanto juega solo: busca pastillas por caminos seguros y huye si no hay", fChica, _RGBA32(150, 255, 170, 160 + 90 * SIN(ahora * 3)), -1
            END IF
        CASE 5
            Cartel 470: Cartel 470 ' (dos capas: se lee mejor sobre el fondo)
            Texto 0, ALTO / 2 - 215, "ACERCA DE GLOTÓN", fMedia, _RGB32(255, 215, 90), -1
            Texto 0, ALTO / 2 - 165, "Versión " + VERSION_JUEGO, fChica, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 - 120, "Juego original de Carlos Mammoli", fMedia, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 - 75, "(c) 2026 Carlos Mammoli · MG Digital", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2 - 48, "Licencia MIT · el código fuente viene con el juego", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2 - 4, "Hecho en BASIC con QB64-PE", fChica, _RGB32(180, 200, 230), -1
            Texto 0, ALTO / 2 + 22, "Tipografía DejaVu Sans Bold", fChica, _RGB32(180, 200, 230), -1
            Texto 0, ALTO / 2 + 68, "Más programas y el repositorio APT:  mammoli.ar/apt", fChica, _RGB32(150, 255, 170), -1
            Texto 0, ALTO / 2 + 100, "Tus récords se guardan en tu carpeta personal", fChica, _RGB32(150, 150, 150), -1
            Texto 0, ALTO / 2 + 188, "Apretá cualquier tecla para volver", fChica, _RGBA32(255, 255, 255, 160 + 90 * SIN(ahora * 3)), -1
        CASE 2
            Cartel 120
            Texto 0, ALTO / 2 - 40, "PAUSA", fGrande, _RGB32(255, 255, 255), -1
        CASE 3
            Cartel 200
            Texto 0, ALTO / 2 - 85, "FIN DEL JUEGO", fGrande, _RGB32(255, 90, 80), -1
            Texto 0, ALTO / 2 + 5, "Puntos: " + LTRIM$(STR$(puntos)) + "   ·   Nivel " + LTRIM$(STR$(nivel)), fMedia, _RGB32(255, 255, 255), -1
            Texto 0, ALTO / 2 + 50, "ENTER para volver al título", fChica, _RGB32(180, 200, 230), -1
        CASE 4
            Cartel 220
            Texto 0, ALTO / 2 - 95, "¡NUEVO RÉCORD! Puesto " + LTRIM$(STR$(puesto)), fMedia, _RGB32(255, 215, 90), -1
            Texto 0, ALTO / 2 - 45, "Escribí tu nombre y apretá ENTER", fChica, _RGB32(220, 220, 220), -1
            Texto 0, ALTO / 2, nombre + MID$("_ ", (INT(ahora * 3) MOD 2) + 1, 1), fGrande, _RGB32(255, 255, 255), -1
    END SELECT

    IF (modo = 1 OR modo = 2) OR (modo = 0 AND modoCaptura AND ahora > 2.5) THEN
        IF fase = 0 THEN ' al empezar cada vida
            t = tJuego - faseDesde
            Texto 0, ALTO / 2 - 60, "NIVEL " + LTRIM$(STR$(nivel)), fGrande, _RGBA32(255, 255, 255, 230 * (1 - t / 1.8)), -1
            Texto 0, ALTO / 2 + 30, "¡LISTOS!", fMedia, _RGB32(255, 230, 90), -1
            IF avisoNuevo <> "" THEN Texto 0, ALTO / 2 + 70, avisoNuevo, fChica, _RGB32(255, 160, 120), -1
        ELSEIF fase = 3 THEN
            Texto 0, ALTO / 2 - 50, "¡NIVEL COMPLETO!", fGrande, _RGB32(255, 255, 255), -1
        END IF
    END IF
    IF destello > 0 THEN LINE (0, 0)-(ANCHO - 1, ALTO - 1), _RGBA32(255, 255, 255, 255 * destello), BF

    ' Se copia el cuadro terminado a la pantalla, corrido al azar si hay temblor
    _DEST 0
    CLS , _RGB32(0, 0, 0)
    ox2 = (RND - .5) * 2 * sacudida: oy2 = (RND - .5) * 2 * sacudida
    _PUTIMAGE (ox2, oy2), lienzo
    _DISPLAY
END SUB

' --------------------------------------- Records -------------------------------------------
SUB CargarRecords
    DIM f AS INTEGER, i AS INTEGER, l AS STRING, p AS INTEGER
    FOR i = 1 TO 5: recNombre(i) = "": recPuntos(i) = 0: NEXT
    IF NOT _FILEEXISTS(rutaRecords) THEN EXIT SUB
    f = FREEFILE
    OPEN rutaRecords FOR INPUT AS #f
    i = 0
    DO WHILE NOT EOF(f) AND i < 5
        LINE INPUT #f, l
        p = INSTR(l, ",")
        IF p > 0 THEN i = i + 1: recNombre(i) = LEFT$(l, p - 1): recPuntos(i) = VAL(MID$(l, p + 1))
    LOOP
    CLOSE #f
END SUB

SUB GuardarRecords
    DIM f AS INTEGER, i AS INTEGER
    f = FREEFILE
    OPEN rutaRecords FOR OUTPUT AS #f
    FOR i = 1 TO 5
        IF recPuntos(i) > 0 THEN PRINT #f, recNombre(i) + "," + LTRIM$(STR$(recPuntos(i)))
    NEXT
    CLOSE #f
END SUB

FUNCTION PuestoRecord% (p AS LONG)
    DIM i AS INTEGER
    IF p <= 0 THEN EXIT FUNCTION
    FOR i = 1 TO 5
        IF p > recPuntos(i) THEN PuestoRecord% = i: EXIT FUNCTION
    NEXT
END FUNCTION

SUB InsertarRecord (lugar AS INTEGER)
    DIM i AS INTEGER
    FOR i = 5 TO lugar + 1 STEP -1
        recNombre(i) = recNombre(i - 1): recPuntos(i) = recPuntos(i - 1)
    NEXT
    recNombre(lugar) = "": recPuntos(lugar) = puntos
END SUB
