--!strict
local Puntuacion = require("../../src/shared/Puntuacion")
local check = require("../check")

return {
	{
		name = "rechaza lo que no es un entero de 1 a 5",
		run = function()
			local p = Puntuacion.nueva()
			for _, malo in { 0, 6, 4.5, 0 / 0, math.huge, "5", {}, false } :: { any } do
				check(p:calificar(1, 2, malo) == false, `aceptó {tostring(malo)}`)
			end
			check(p:calificar(1, 2, nil) == false, "aceptó nil")
			check(p:voto(1, 2) == nil)
		end,
	},
	{
		name = "nadie se califica a sí mismo",
		run = function()
			local p = Puntuacion.nueva()
			check(p:calificar(1, 1, 5) == false)
			check(#p:podio({ 1 }) == 0)
		end,
	},
	{
		name = "la nueva calificación reemplaza a la anterior",
		run = function()
			local p = Puntuacion.nueva()
			check(p:calificar(1, 2, 2))
			check(p:calificar(1, 2, 4))
			check(p:voto(1, 2) == 4)
			check(p:podio({ 2 })[1].promedio == 4)
		end,
	},
	{
		name = "los empates comparten lugar y el cuarto queda fuera",
		run = function()
			local p = Puntuacion.nueva()
			p:calificar(1, 10, 5)
			p:calificar(1, 20, 5)
			p:calificar(1, 30, 3)
			p:calificar(1, 40, 2)
			local podio = p:podio({ 40, 30, 20, 10 })
			check(#podio == 3, `salieron {#podio}`)
			check(podio[1].id == 10 and podio[1].lugar == 1)
			check(podio[2].id == 20 and podio[2].lugar == 1)
			check(podio[3].id == 30 and podio[3].lugar == 3)
		end,
	},
	{
		name = "sin votos no hay ganador",
		run = function()
			check(#Puntuacion.nueva():podio({ 10, 20, 30 }) == 0)
		end,
	},
	{
		name = "quien no recibió votos no entra al podio",
		run = function()
			local p = Puntuacion.nueva()
			p:calificar(1, 10, 1)
			local podio = p:podio({ 10, 20 })
			check(#podio == 1 and podio[1].id == 10)
		end,
	},
	{
		name = "quitar borra lo dado y lo recibido",
		run = function()
			local p = Puntuacion.nueva()
			p:calificar(1, 2, 5)
			p:calificar(2, 1, 5)
			p:calificar(3, 2, 1)
			p:quitar(1)
			check(p:voto(1, 2) == nil)
			check(p:voto(2, 1) == nil)
			check(p:podio({ 2 })[1].promedio == 1)
		end,
	},
}
