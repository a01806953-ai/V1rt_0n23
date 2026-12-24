# Cómo probar el juego en Roblox Studio

El código de Roblox (ropa, pasarela e interfaz) **todavía no se ha ejecutado**.
Esta es la primera prueba real, así que anota todo lo que falle.

## Abrir
1. En GitHub, entra a la última ejecución de **Verificar** y descarga
   `desfile-rbxl`.
2. Descomprime y abre `desfile.rbxl` con Roblox Studio.
3. En la configuración del juego, deja el tipo de avatar en **R15** (la ropa 3D
   no funciona con R6).

## Probar con 3 jugadores
En el menú desplegable de modos de prueba (junto al botón **Play**), elige
**Server & Clients**, pon **3** clientes y pulsa **Play** (o F7). Se abren un
servidor y 3 ventanas. Para cerrar todo, pulsa **End Session**.

| Fase | Qué revisar |
|---|---|
| Espera | Con menos de 3 dice "Esperando jugadores" |
| Tema | Aparece un tema y un reloj de 5 s |
| Vestirse | Cada botón cambia la ropa; **Quitar** la retira; 90 s |
| Pasarela | El que desfila camina ida y vuelta y no puede moverse; los otros ven 5 estrellas |
| Resultados | Podio con promedios; al acabar, cada quien recupera su avatar |

**Terminado cuando** los 3 completan dos rondas seguidas sin errores.

Para no esperar los 90 s en cada intento, en Studio abre en el Explorador
`ReplicatedStorage > Shared > Config` y baja `Vestirse` antes de arrancar.

## Qué anotar
- Mensajes rojos o amarillos en la ventana **Output** (con una captura basta).
- Prendas que no cargan: en la ventana **Output** del **servidor**, busca
  "no se pudo cambiar la ropa".

## Más casos
- Con **4 jugadores**, cierra la ventana de quien está desfilando: debe pasar al
  siguiente.
- Cierra una ventana y deja 2: debe volver a "Esperando jugadores".
- Reinicia tu personaje mientras te vistes: debe recuperar la ropa elegida.

## Al publicar
En el panel de creador, pon el máximo de jugadores por servidor en **8**.
