--!strict
local Ronda = require("../../src/shared/Ronda")
local Config = require("../../src/shared/Config")
local check = require("../check")

-- azar(n) = n deja el orden de llegada, así las pruebas saben quién desfila.
local function nueva(cuantos: number, azar: ((number) -> number)?)
	local r = Ronda.nueva(Config, azar or function(n: number)
		return n
	end)
	for id = 1, cuantos do
		r:entrar(id)
	end
	return r
end

-- Avanza hasta la fase pedida y devuelve el instante en que empezó.
local function hasta(r, fase: string): number
	local ahora = 0
	for _ = 1, 1000 do
		r:avanzar(ahora)
		if r.fase == fase then
			return ahora
		end
		ahora += 1
	end
	error(`no llegó a {fase}`)
end

return {
	{
		name = "con 2 espera y con 3 arranca",
		run = function()
			local r = nueva(2)
			r:avanzar(0)
			check(r.fase == "Espera")
			local estado = r:estado(0)
			check(estado.tema == nil and estado.restante == 0)
			r:entrar(3)
			r:avanzar(0)
			check(r.fase == "Tema")
			check(r:estado(0).restante == 5)
			check(r:estado(0).tema ~= nil)
		end,
	},
	{
		name = "las fases duran lo acordado",
		run = function()
			local r = nueva(3)
			local function en(ahora: number, fase: string, quien: number?)
				r:avanzar(ahora)
				check(r.fase == fase, `en t={ahora} estaba en {r.fase}`)
				check(r:estado(ahora).enPasarela == quien, `en t={ahora} desfilaba otro`)
			end
			en(0, "Tema")
			en(4.9, "Tema")
			en(5, "Vestirse")
			en(94.9, "Vestirse")
			en(95, "Pasarela", 1)
			en(106.9, "Pasarela", 1)
			en(107, "Pasarela", 2)
			en(119, "Pasarela", 3)
			en(131, "Resultados")
			en(140.9, "Resultados")
			en(141, "Tema")
		end,
	},
	{
		name = "solo se califica en Pasarela y a quien desfila",
		run = function()
			local r = nueva(3)
			hasta(r, "Vestirse")
			check(r:calificar(2, 1, 5) == false)
			hasta(r, "Pasarela")
			check(r:calificar(2, 3, 5) == false, "3 todavía no desfila")
			check(r:calificar(1, 1, 5) == false, "a sí mismo")
			check(r:calificar(99, 1, 5) == false, "no está en la partida")
			check(r:calificar(2, 1, 5))
			check(r:voto(2) == 5)
		end,
	},
	{
		name = "si se va quien desfila, sigue el siguiente con 12 s completos",
		run = function()
			local r = nueva(4)
			local ahora = hasta(r, "Pasarela") + 7
			r:salir(1, ahora)
			check(r.fase == "Pasarela")
			check(r:estado(ahora).enPasarela == 2)
			check(r:estado(ahora).restante == 12)
		end,
	},
	{
		name = "si se va quien ya desfiló, no se salta a nadie",
		run = function()
			local r = nueva(4)
			local ahora = hasta(r, "Pasarela") + 12
			r:avanzar(ahora)
			check(r:estado(ahora).enPasarela == 2)
			r:salir(1, ahora)
			check(r:estado(ahora).enPasarela == 2)
			r:avanzar(ahora + 12)
			check(r:estado(ahora + 12).enPasarela == 3)
		end,
	},
	{
		name = "con menos de 3 jugadores se cancela desde cualquier fase",
		run = function()
			for _, fase in { "Tema", "Vestirse", "Pasarela", "Resultados" } do
				local r = nueva(3)
				local ahora = hasta(r, fase)
				r:salir(3, ahora)
				check(r.fase == "Espera", `no canceló en {fase}`)
				check(r:estado(ahora).enPasarela == nil)
				check(r:compite(1) == false)
			end
		end,
	},
	{
		name = "quien entra tarde califica ya y compite en la siguiente",
		run = function()
			local r = nueva(3)
			hasta(r, "Vestirse")
			r:entrar(4)
			check(r:compite(4) == false)
			local ahora = hasta(r, "Pasarela")
			check(r:calificar(4, 1, 3))
			while r.fase ~= "Tema" do
				ahora += 1
				r:avanzar(ahora)
			end
			check(r:compite(4))
		end,
	},
	{
		name = "con 10 jugadores compiten los primeros 8",
		run = function()
			local r = nueva(10)
			r:avanzar(0)
			check(r:compite(8))
			check(r:compite(9) == false and r:compite(10) == false)
		end,
	},
	{
		name = "si se van todos los que competían, pasa a Resultados",
		run = function()
			local r = nueva(11)
			local ahora = hasta(r, "Vestirse")
			for id = 1, 8 do
				r:salir(id, ahora)
			end
			check(r.fase == "Vestirse")
			r:avanzar(ahora + 90)
			check(r.fase == "Resultados")
		end,
	},
	{
		name = "el tema no se repite en rondas seguidas",
		run = function()
			local r = nueva(3, function()
				return 1
			end)
			local ahora = hasta(r, "Tema")
			local anterior = r:estado(ahora).tema
			for _ = 1, 4 do
				while r.fase == "Tema" do
					ahora += 1
					r:avanzar(ahora)
				end
				while r.fase ~= "Tema" do
					ahora += 1
					r:avanzar(ahora)
				end
				local tema = r:estado(ahora).tema
				check(tema ~= anterior, `repitió {tostring(tema)}`)
				anterior = tema
			end
		end,
	},
	{
		name = "el podio solo se ve en Resultados",
		run = function()
			local r = nueva(3)
			hasta(r, "Pasarela")
			r:calificar(2, 1, 4)
			check(r:estado(0).podio == nil)
			local ahora = hasta(r, "Resultados")
			local podio = assert(r:estado(ahora).podio)
			check(#podio == 1 and podio[1].id == 1 and podio[1].promedio == 4)
		end,
	},
}
