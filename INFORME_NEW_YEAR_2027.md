# JC New Year 2027 – Informe

Instalación: reemplazar la carpeta `jc_event` (debe llamarse así) y reiniciar.

## Contenido
- Bienvenida, registro, inicio y fin del evento, panel de estado (`/jcny_dashboard`) y ayuda (`/jcny_help`).
- Número 2027 gigante: 4 piezas (solo Creative).
- Decoraciones con receta: string_lights, bunting, banner, party_lantern, confetti_carpet, midnight_candle,
  toast_table, gift_pile, star_lamp, champagne_tower, giant_star, hourglass.
- Lanzador de fuegos artificiales y cañón de confeti, con receta.
- Dos memoriales.
- Ítems: cup, firework_rocket, confetti_popper, sparkler, lucky_grapes, sweet_bread, pocket_watch,
  party_horn, surprise_box, light_sword.
- Recetas de ítems: confetti_popper, firework_rocket, sparkler, cup, sweet_bread, light_sword.
Las recetas usan default, dye y farming (Minetest Game).

## Lanzadores
Clic derecho: horarios `HH:MM` u `HH:MM:SS` separados por coma (hora local del servidor), duración,
TURN ON / TURN OFF. El de fuegos permite: al azar, Just-Craft, 2027 o ambos.
Solo puede configurarlos quien tiene permiso de construir en esa posición.

## Rendimiento
- Las decoraciones son nodos fijos, sin temporizadores ni variantes.
- Un lanzador usa temporizador solo si está encendido o tiene horario.
- Cada efecto usa pocos generadores de partículas o un solo objeto.

## Lo que se movió a `torre_del_reloj`
Relojes, pantallas y paneles, luces, estructura, pista, parlantes, bola de espejos, arco, globos,
consolas, programador y vara. Se entrega aparte; sin él, esos bloques ya colocados aparecen como desconocidos.
Los lanzadores ya colocados se conservan, pero hay que volver a cargar su configuración.

## Probado en juego (Luanti 5.15.0, un jugador)
Carga sin errores; 20 recetas; decoraciones y número 2027; espada; memoriales; lanzador con horario y
texto Just-Craft. Navidad registra los mismos nombres que antes.

## No probado
Fabricar a mano en la mesa; varios jugadores; rendimiento con muchos lanzadores; tu versión y otros mods.

## Pendiente
Entidades y misiones definitivas y sus recompensas.
