# Diseño: Desfile, primera versión

Estado: **aprobado** el 24 de diciembre de 2026.

## Para qué
Un juego de moda en Roblox donde los jugadores se visten según un tema, desfilan
y se califican. Más adelante venderá ropa diseñada por el dueño para generar
ingresos. La primera versión solo comprueba que la ronda sea divertida.

## Formas consideradas
| Forma | A favor | En contra |
|---|---|---|
| **A. Pasarela en vivo (elegida por el dueño)** | La más divertida en grupo; el ganador se puede exhibir en la tienda | Necesita varios jugadores; compite con juegos ya populares |
| B. Duelos 1 contra 1 | Rápida y fácil | Los demás solo miran |
| C. Votación en diferido | Funciona con un solo jugador | Menos fiesta; hay que guardar y moderar outfits |

## La ronda
De 3 a 8 jugadores por servidor.

| Fase | Duración | Qué pasa |
|---|---|---|
| Espera | hasta que haya 3 | Los jugadores aguardan |
| Tema | 5 s | Se anuncia un tema al azar, sin repetir el anterior |
| Vestirse | 90 s | Cada quien arma su outfit desde el guardarropa del juego |
| Pasarela | 12 s por persona | Desfilan de uno en uno y los demás califican de 1 a 5 |
| Resultados | 10 s | Podio de los tres mejores; luego vuelve a Tema o a Espera |

## Reglas
- Nadie se califica a sí mismo.
- Se puede cambiar la calificación mientras la persona sigue en la pasarela.
- Las calificaciones se ocultan hasta el podio.
- Gana el promedio más alto. Los empates comparten lugar. Sin votos, promedio 0;
  si todos tienen 0, no hay ganador.
- Quien entra con la ronda empezada puede calificar, pero compite en la siguiente.
- Si alguien se sale, desaparece de la ronda y sus calificaciones se borran.
- Si quedan menos de 3 jugadores, la ronda se cancela y vuelve a Espera.

## Piezas
| Pieza | Dónde | Qué hace |
|---|---|---|
| Ronda | `src/shared` | Máquina de fases, sin servicios de Roblox |
| Puntuación | `src/shared` | Recibe calificaciones y ordena el podio, sin servicios |
| Configuración | `src/shared` | Tiempos, jugadores, temas y guardarropa |
| Servidor | `src/server` | Conecta la ronda con los jugadores, viste personajes y mueve el desfile |
| Interfaz | `src/client` | Tema, reloj, guardarropa, estrellas y podio, con `vide` |

El servidor decide todo. El cliente solo pide: ponerse una prenda de la lista, o
calificar (entero de 1 a 5, a quien está desfilando). Cada petición se valida y
se limita su frecuencia.

## Decisiones técnicas
- **Guardarropa:** lista de identificadores de prendas del catálogo en la
  configuración, aplicadas con `HumanoidDescription`. Después se cambian por la
  ropa del dueño. Hay que comprobar en Studio que cada prenda carga.
- **muster:** su votación es de una sola opción y sus rondas son de mapas, así
  que la ronda y la puntuación se escriben nuevas. Se quita del proyecto de Rojo.
- **ProfileStore:** no se usa todavía porque nada se guarda. Entra con la tienda.
- **Escenario:** pasarela sencilla hecha con bloques; se mejora después.

## Fuera de esta versión
Tienda, pagos, guardar datos, recompensas, prendas propias, música y ropa 3D.

## Lo que no debe pasar
- Ventajas pagadas en la calificación.
- Logos o marcas ajenas.

## Cómo se prueba
- Ronda y puntuación: pruebas automáticas con Lune.
- Juego completo: prueba local en Studio con 3 jugadores, hecha por el dueño (o
  con Claude conectado a Studio desde su laptop).

**Terminado cuando** 3 jugadores completan dos rondas seguidas sin errores.

## Pendiente del dueño
Estilo de ropa. Mientras tanto, temas generales: *Calle*, *Gala*, *Playa*,
*Invierno*, *Años 2000*.

## A criterio de quien programe
Nombres de archivos, aspecto de la interfaz y forma del escenario.
