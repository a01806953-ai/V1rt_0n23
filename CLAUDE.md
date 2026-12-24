# Desfile: juego de moda en Roblox

## Objetivo
Cada jugador arma un outfit, desfila y los demás votan. Los looks ganadores
aparecen en una tienda que vende ropa diseñada por el dueño del repo.

Estado: el dueño aprobó el diseño el 24 de diciembre de 2026. La primera
versión está en `src/` y falta probarla en Studio (ver PRUEBA.md).

Estilo de ropa: PENDIENTE (preguntar antes de diseñar prendas).

## Paso 1: buscar en GitHub
Usar estas búsquedas exactas, una por necesidad:

| Necesidad | Búsqueda |
|---|---|
| Guardar datos y compras | `roblox datastore session locking language:Luau archived:false` |
| Rondas y turnos | `roblox round system language:Luau archived:false` |
| Votación | `roblox voting language:Luau archived:false` |
| Avatar y catálogo | `roblox avatar editor catalog language:Luau archived:false` |
| Interfaz | `topic:roblox ui library language:Luau stars:>200 archived:false` |

Filtros para aceptar un repo:
1. No está archivado y tiene cambios en los últimos 12 meses.
2. Tiene licencia que permite usarlo en un juego que gana dinero (MIT,
   Apache-2.0 o MPL-2.0). Sin licencia, se descarta.
3. Tiene README con instrucciones.
4. Se lee el código antes de instalarlo. Se descarta si usa `require(<número>)`,
   `loadstring`, `getfenv` o manda datos a un servidor externo sin explicarlo.

Excepción aprobada: ProfileStore, aunque su último cambio es de julio de 2025.

Entregar por cada necesidad: máximo 3 opciones con enlace, estrellas, fecha del
último cambio, licencia y una recomendación.

## Paso 2: diseñar
Proponer 2 o 3 formas de armar el juego, con ventajas y desventajas, y esperar
a que el dueño elija.

## Paso 3: construir la primera versión
Solo: una ronda de vestirse, desfile, votación y ganador. La tienda va después.

## Reglas
- Diseños originales, sin logos ni marcas ajenas.
- Nunca guardar contraseñas, cookies ni claves en el repo.
- Publicar y manejar pagos lo hace el dueño.
- Confirmar precios y requisitos en la documentación oficial
  (https://create.roblox.com/docs) antes de gastar Robux.
