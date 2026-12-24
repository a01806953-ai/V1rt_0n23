--!strict
-- La caminata de quien desfila. La mueve su propio cliente, que es quien controla la física
-- de su personaje: una orden del servidor se pierde al apagar los controles.
local SEGUNDOS_DE_IDA = 5

export type Dependencias = {
	controles: any,
	humanoide: () -> any,
	-- Puntos de inicio y final de la pasarela.
	recorrido: () -> (any, any),
	reloj: () -> number,
	quieto: any, -- Vector3.zero
}

local Desfile = {}

function Desfile.nuevo(deps: Dependencias)
	local activo = false
	local comienzo: number? = nil
	local desfile = {}

	function desfile.actualizar(_: any, desfila: boolean)
		if desfila == activo then
			return
		end
		activo = desfila
		comienzo = nil
		if desfila then
			deps.controles:Disable()
			return
		end
		local humanoide = deps.humanoide()
		if humanoide then
			humanoide:Move(deps.quieto)
		end
		deps.controles:Enable()
	end

	-- Se llama varias veces por segundo: repetir la orden evita que se pierda o caduque.
	function desfile.paso(_: any)
		if not activo then
			return
		end
		local humanoide = deps.humanoide()
		local inicio, final = deps.recorrido()
		if not humanoide or not inicio then
			return
		end
		local desde: number = comienzo or deps.reloj()
		comienzo = desde
		humanoide:MoveTo(if deps.reloj() - desde < SEGUNDOS_DE_IDA then final else inicio)
	end

	return desfile
end

return Desfile
