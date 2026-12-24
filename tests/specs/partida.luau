--!strict
local Partida = require("../../src/server/Partida")
local Ronda = require("../../src/shared/Ronda")
local Config = require("../../src/shared/Config")
local check = require("../check")

-- Un mundo falso que anota lo que la partida le pide.
local function preparar(cuantos: number, fallar: boolean?)
	local llamadas: { string } = {}
	local estados: { [number]: any } = {}
	local outfits: { [number]: any } = {}
	local avisos = 0
	local function anotar(texto: string)
		table.insert(llamadas, texto)
		if fallar then
			error("la prenda no cargó")
		end
	end
	local partida = Partida.nueva({
		Ronda = Ronda,
		config = Config,
		azar = function(n: number)
			return n
		end,
		avisar = function(_: string)
			avisos += 1
		end,
		mundo = {
			vestir = function(id: number, outfit: any)
				outfits[id] = outfit
				anotar(`vestir {id}`)
			end,
			subir = function(id: number)
				anotar(`subir {id}`)
			end,
			bajar = function(id: number)
				anotar(`bajar {id}`)
			end,
			restaurar = function(id: number)
				anotar(`restaurar {id}`)
			end,
			enviar = function(id: number, estado: any)
				estados[id] = estado
			end,
		},
	})
	for id = 1, cuantos do
		partida:entrar(id, `J{id}`, 0)
	end

	local t = {}
	t.partida, t.llamadas, t.estados, t.outfits = partida, llamadas, estados, outfits
	function t.avisos()
		return avisos
	end
	function t.veces(texto: string): number
		local n = 0
		for _, llamada in llamadas do
			if llamada == texto then
				n += 1
			end
		end
		return n
	end
	return t
end

-- Tiempos con azar(n) = n: Tema 0, Vestirse 5, Pasarela 95/107/119, Resultados 131, Tema 141.
local function correr(partida, ...: number)
	for _, ahora in { ... } do
		partida:avanzar(ahora)
	end
end

local HATO = 2551510151

return {
	{
		name = "solo viste quien compite, en Vestirse y con prendas de su categoría",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0)
			check(t.partida:vestir(1, "Sombrero", HATO, 1) == false, "todavía es Tema")
			correr(t.partida, 5)
			check(t.partida:vestir(1, "Sombrero", HATO, 6) == true)
			check(t.outfits[1].Sombrero == HATO)
			check(t.estados[1].outfit.Sombrero == HATO)
			check(t.partida:vestir(1, "Sombrero", 1711661, 7) == false, "es una camiseta")
			check(t.partida:vestir(1, "Nada", 1711661, 8) == false)
			check(t.partida:vestir(1, {}, "x", 9) == false)
			check(t.partida:vestir(1, "Sombrero", 0 / 0, 10) == false)
			check(t.partida:vestir(99, "Sombrero", HATO, 11) == false)
			check(t.partida:vestir(1, "Sombrero", nil, 12) == true, "quitar")
			check(t.outfits[1].Sombrero == nil)
		end,
	},
	{
		name = "al entrar en Vestirse viste a cada competidor sin prendas",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			for id = 1, 3 do
				check(t.veces(`vestir {id}`) == 1)
				check(next(t.outfits[id]) == nil)
			end
		end,
	},
	{
		name = "la sexta petición en el mismo segundo se rechaza",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			for _ = 1, 5 do
				check(t.partida:vestir(1, "Sombrero", HATO, 6))
			end
			check(t.partida:vestir(1, "Sombrero", HATO, 6.5) == false)
			check(t.partida:vestir(2, "Sombrero", HATO, 6.5), "el límite es por jugador")
			check(t.partida:vestir(1, "Sombrero", HATO, 7))
		end,
	},
	{
		name = "califica a quien desfila y el voto solo lo ve quien lo dio",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5, 95)
			check(t.estados[2].enPasarela == 1 and t.estados[2].nombreEnPasarela == "J1")
			check(t.partida:calificar(2, 1, 4, 96))
			check(t.estados[2].miVoto == 4)
			check(t.estados[3].miVoto == nil)
			check(t.partida:calificar(2, "1", 4, 97) == false)
			check(t.partida:calificar(2, 3, 4, 98) == false)
			check(t.partida:calificar(2, 1, 0 / 0, 99) == false)
		end,
	},
	{
		name = "quien entra a media ronda recibe la fase, califica y no viste",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			t.partida:entrar(4, "J4", 10)
			t.partida:listo(4, 10)
			check(t.estados[4].fase == "Vestirse" and t.estados[4].compite == false)
			check(t.estados[4].tema ~= nil and t.estados[4].restante == 85)
			check(t.partida:vestir(4, "Sombrero", HATO, 11) == false)
			correr(t.partida, 95)
			check(t.partida:calificar(4, 1, 3, 96))
		end,
	},
	{
		name = "al reaparecer recupera su outfit y vuelve a la pasarela",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			t.partida:vestir(1, "Sombrero", HATO, 6)
			t.outfits[1] = nil
			t.partida:reaparecio(1, 7)
			check(t.outfits[1].Sombrero == HATO)
			correr(t.partida, 95)
			local antes = t.veces("subir 1")
			t.partida:reaparecio(1, 96)
			check(t.veces("subir 1") == antes + 1)
		end,
	},
	{
		name = "sube y baja de la pasarela en orden",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5, 95, 107, 119, 131)
			for id = 1, 3 do
				check(t.veces(`subir {id}`) == 1 and t.veces(`bajar {id}`) == 1, `jugador {id}`)
			end
		end,
	},
	{
		name = "si el mundo falla, la ronda sigue hasta Resultados",
		run = function()
			local t = preparar(3, true)
			correr(t.partida, 0, 5, 95, 107, 119, 131)
			check(t.estados[1].fase == "Resultados")
			check(t.avisos() > 0)
		end,
	},
	{
		name = "al empezar otra ronda se restaura el avatar y se vacía el outfit",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			t.partida:vestir(1, "Sombrero", HATO, 6)
			correr(t.partida, 95, 107, 119, 131)
			check(t.veces("restaurar 1") == 0)
			correr(t.partida, 141)
			check(t.estados[1].fase == "Tema")
			check(t.veces("restaurar 1") == 1)
			check(next(t.estados[1].outfit) == nil)
		end,
	},
	{
		name = "si la ronda se cancela, restaura y avisa a quienes quedan",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5, 95)
			t.partida:salir(3, 96)
			check(t.estados[1].fase == "Espera")
			check(t.veces("restaurar 1") == 1 and t.veces("restaurar 2") == 1)
			check(t.veces("restaurar 3") == 0, "ya se fue")
			check(t.veces("bajar 1") == 1)
		end,
	},
	{
		name = "el podio conserva el nombre de quien se fue en Resultados",
		run = function()
			local t = preparar(4)
			correr(t.partida, 0, 5, 95)
			t.partida:calificar(2, 1, 5, 96)
			correr(t.partida, 107, 119, 131, 143)
			check(t.estados[2].fase == "Resultados")
			t.partida:salir(1, 144)
			t.partida:listo(2, 145)
			check(t.estados[2].podio[1].nombre == "J1")
			check(t.estados[2].podio[1].promedio == 5 and t.estados[2].podio[1].lugar == 1)
		end,
	},
	{
		name = "quien se fue ya no recibe nada",
		run = function()
			local t = preparar(4)
			correr(t.partida, 0, 5)
			t.partida:salir(4, 6)
			t.estados[4] = nil
			t.partida:listo(4, 7)
			correr(t.partida, 95)
			check(t.estados[4] == nil)
			check(t.partida:calificar(4, 1, 5, 96) == false)
		end,
	},
	{
		name = "una prenda que no carga se quita y deja cambiar las demás",
		run = function()
			local t = preparar(3)
			correr(t.partida, 0, 5)
			t.partida:vestir(1, "Sombrero", HATO, 6)
			t.partida:vestir(1, "Camiseta", 1711661, 7)
			t.partida:falloRopa(1, 8)
			check(t.outfits[1].Camiseta == nil, "sigue la prenda que falló")
			check(t.outfits[1].Sombrero == HATO)
			check(t.estados[1].outfit.Camiseta == nil)
			local veces = t.veces("vestir 1")
			t.partida:falloRopa(1, 9)
			check(t.veces("vestir 1") == veces, "no debe quitar más ni reintentar sin fin")
		end,
	},
}
