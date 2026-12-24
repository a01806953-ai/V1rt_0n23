--!strict
-- La parte de la partida que solo existe en Roblox: ropa, pasarela y mensajes.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Espera = require("./Espera")
local Recorrido = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Recorrido")) :: any

local VELOCIDAD_DESFILE = 8

type Outfit = { [string]: number }
type Pedido = { outfit: Outfit? } -- sin outfit: devolver el avatar propio

local CAPAS = {
	Sueter = Enum.AccessoryType.Sweater,
	Chaqueta = Enum.AccessoryType.Jacket,
}

-- Parte del avatar propio sin sombreros, accesorios de cara ni camiseta, y agrega lo elegido.
-- No quita camisa, pantalón ni ropa 3D propia, salvo la de una categoría que se elija.
local function componer(base: HumanoidDescription, outfit: Outfit): HumanoidDescription
	local descripcion = base:Clone()
	descripcion.HatAccessory = if outfit.Sombrero then tostring(outfit.Sombrero) else ""
	descripcion.FaceAccessory = if outfit.Cara then tostring(outfit.Cara) else ""
	descripcion.GraphicTShirt = outfit.Camiseta or 0

	local capas = {}
	local orden = 0
	for _, capa in descripcion:GetAccessories(false) do
		local reemplazada = false
		for categoria, tipo in CAPAS do
			if outfit[categoria] and capa.AccessoryType == tipo then
				reemplazada = true
			end
		end
		if not reemplazada then
			table.insert(capas, capa)
			orden = math.max(orden, capa.Order or 0)
		end
	end
	-- El suéter primero para que la chaqueta quede encima.
	for _, categoria in { "Sueter", "Chaqueta" } do
		local prenda = outfit[categoria]
		if prenda then
			orden += 1
			table.insert(capas, {
				AssetId = prenda,
				AccessoryType = CAPAS[categoria],
				IsLayered = true,
				Order = orden,
			})
		end
	end
	descripcion:SetAccessories(capas, false)
	return descripcion
end

local Mundo = {}

-- `alFallar(id)` se llama si no se pudo aplicar el último outfit pedido.
function Mundo.nuevo(remotoEstado: RemoteEvent, pasarela: BasePart, alFallar: (number) -> ())
	local bases: { [number]: HumanoidDescription } = {}
	local pendientes: { [number]: Pedido } = {}
	local aplicando: { [number]: boolean } = {}

	local function personaje(id: number): (Model?, Humanoid?)
		local jugador = Players:GetPlayerByUserId(id)
		local modelo = jugador and jugador.Character
		local humanoide = modelo and modelo:FindFirstChildOfClass("Humanoid")
		return modelo, humanoide
	end

	local function aplicar(id: number, pedido: Pedido)
		local jugador = Players:GetPlayerByUserId(id)
		if jugador then
			local cargada = Espera.hasta(function()
				return jugador:HasAppearanceLoaded() or jugador.Parent == nil
			end, function()
				task.wait(0.1)
			end, 100)
			if not cargada then
				warn(`la apariencia de {id} no cargó en 10 s; se intenta vestir de todos modos`)
			end
		end
		local modelo, humanoide = personaje(id)
		if not (modelo and humanoide and modelo:IsDescendantOf(workspace)) then
			return -- al reaparecer se vuelve a pedir
		end
		local base = bases[id]
		if not base then
			if not pedido.outfit then
				return -- nunca se le cambió nada
			end
			base = humanoide:GetAppliedDescription()
			bases[id] = base
		end
		local descripcion = if pedido.outfit then componer(base, pedido.outfit) else base
		humanoide:ApplyDescriptionAsync(descripcion)
	end

	-- Aplicar ropa suspende: se hace aparte y, si llegan varios cambios, solo cuenta el último.
	local function pedirRopa(id: number, pedido: Pedido)
		pendientes[id] = pedido
		if aplicando[id] then
			return
		end
		aplicando[id] = true
		task.spawn(function()
			while pendientes[id] do
				local siguiente = pendientes[id]
				pendientes[id] = nil
				local ok, err = pcall(aplicar, id, siguiente)
				if not ok then
					warn(`no se pudo cambiar la ropa de {id}: {err}`)
					if siguiente.outfit and not pendientes[id] then
						alFallar(id)
					end
				end
			end
			aplicando[id] = nil
		end)
	end

	local mundo = {}

	function mundo.vestir(id: number, outfit: Outfit)
		pedirRopa(id, { outfit = outfit })
	end

	function mundo.restaurar(id: number)
		pedirRopa(id, {})
	end

	-- Aquí solo se coloca al personaje; la caminata la hace su cliente (ver Desfile).
	function mundo.subir(id: number)
		local modelo, humanoide = personaje(id)
		if not (modelo and humanoide) then
			return
		end
		local inicio, final = Recorrido.puntos(pasarela)
		local arriba = Vector3.new(0, 3, 0)
		humanoide.Sit = false
		humanoide.WalkSpeed = VELOCIDAD_DESFILE
		modelo:PivotTo(CFrame.lookAt(inicio + arriba, final + arriba))
	end

	function mundo.bajar(id: number)
		local modelo, humanoide = personaje(id)
		if not (modelo and humanoide) then
			return
		end
		humanoide.WalkSpeed = StarterPlayer.CharacterWalkSpeed
		local salida = workspace:FindFirstChildOfClass("SpawnLocation")
		if salida then
			modelo:PivotTo(salida.CFrame + Vector3.new(0, 4, 0))
		end
	end

	function mundo.enviar(id: number, estado: any)
		local jugador = Players:GetPlayerByUserId(id)
		if jugador then
			remotoEstado:FireClient(jugador, estado)
		end
	end

	function mundo.olvidar(id: number)
		bases[id] = nil
		pendientes[id] = nil
	end

	return mundo
end

return Mundo
