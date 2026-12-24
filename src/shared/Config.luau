--!strict
-- Valores del juego. Aquí se cambian tiempos, temas y prendas.
return {
	minJugadores = 3,
	maxCompetidores = 8,
	duracion = { Tema = 5, Vestirse = 90, Pasarela = 12, Resultados = 10 },
	temas = { "Calle", "Gala", "Playa", "Invierno", "Años 2000" },
	categorias = { "Sombrero", "Cara", "Camiseta", "Sueter", "Chaqueta" },
	-- Identificadores del catálogo tomados de los ejemplos de la documentación oficial
	-- (characters/appearance). Falta comprobar en Studio que cada uno carga.
	guardarropa = {
		Sombrero = { 2551510151, 2535600138 },
		Cara = { 2535420239 },
		Camiseta = { 1711661 },
		Sueter = { 6984769289 },
		Chaqueta = { 6984767443 },
	} :: { [string]: { number } },
	peticionesPorSegundo = 5,
}
