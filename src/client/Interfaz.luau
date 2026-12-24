--!strict
-- Lo que ve cada jugador. Solo muestra el estado del servidor y le pide cambios.
local Players = game:GetService("Players")

local Medidas = require("./Medidas")

local FONDO = Color3.fromRGB(28, 28, 36)
local BOTON = Color3.fromRGB(58, 58, 72)
local ELEGIDO = Color3.fromRGB(214, 90, 140)
local TEXTO = Color3.fromRGB(245, 245, 245)

local NOMBRES = {
	Sombrero = "Sombrero",
	Cara = "Lentes",
	Camiseta = "Camiseta",
	Sueter = "Suéter",
	Chaqueta = "Chaqueta",
}

local Interfaz = {}

function Interfaz.crear(vide: any, config: any, remotos: Instance, fuente: () -> any): Instance
	local create = vide.create
	local yo = Players.LocalPlayer.UserId
	local vestirRemoto = remotos:WaitForChild("Vestir") :: RemoteEvent
	local calificarRemoto = remotos:WaitForChild("Calificar") :: RemoteEvent

	local function fase(): string
		local estado = fuente()
		return if estado then estado.fase else ""
	end

	-- Cuenta atrás local a partir de lo que mandó el servidor.
	local final = 0
	local reloj = vide.source(0)
	vide.effect(function()
		local estado = fuente()
		if estado then
			final = time() + estado.restante
			reloj(math.ceil(estado.restante))
		end
	end)
	local contador = task.spawn(function()
		while true do
			task.wait(0.2)
			reloj(math.max(0, math.ceil(final - time())))
		end
	end)
	vide.cleanup(contador)

	local function titulo(): string
		local estado = fuente()
		if not estado then
			return "Cargando…"
		elseif estado.fase == "Espera" then
			return `Esperando jugadores (mínimo {config.minJugadores})`
		elseif estado.fase == "Tema" then
			return `Tema: {estado.tema}`
		elseif estado.fase == "Vestirse" then
			return if estado.compite
				then `Vístete: {estado.tema}`
				else "Llegaste a media ronda: compites en la siguiente"
		elseif estado.fase == "Pasarela" then
			return if estado.enPasarela == yo
				then "¡Es tu turno!"
				else `{estado.nombreEnPasarela} · {estado.tema}`
		end
		return "Resultados"
	end

	local function texto(propiedades: { [any]: any })
		local base: { [any]: any } = {
			BackgroundTransparency = 1,
			TextColor3 = TEXTO,
			Font = Enum.Font.GothamBold,
			TextScaled = true,
		}
		for clave, valor in propiedades do
			base[clave] = valor
		end
		return create("TextLabel")(base)
	end

	local function boton(propiedades: { [any]: any })
		local base: { [any]: any } = {
			BackgroundColor3 = BOTON,
			TextColor3 = TEXTO,
			Font = Enum.Font.GothamBold,
			TextSize = 16,
			create("UICorner")({}),
		}
		for clave, valor in propiedades do
			if type(clave) == "number" then
				table.insert(base, valor)
			else
				base[clave] = valor
			end
		end
		return create("TextButton")(base)
	end

	local function fila(orden: number, hijos: { any })
		local propiedades: { [any]: any } = {
			LayoutOrder = orden,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, Medidas.fila),
			create("UIListLayout")({
				FillDirection = Enum.FillDirection.Horizontal,
				HorizontalAlignment = Enum.HorizontalAlignment.Center,
				SortOrder = Enum.SortOrder.LayoutOrder,
				Padding = UDim.new(0, 6),
			}),
		}
		for _, hijo in hijos do
			table.insert(propiedades, hijo)
		end
		return create("Frame")(propiedades)
	end

	local guardarropa: { any } = {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.98),
		Size = UDim2.fromOffset(480, Medidas.altoGuardarropa(#config.categorias)),
		BackgroundTransparency = 1,
		Visible = function()
			local estado = fuente()
			return fase() == "Vestirse" and estado.compite
		end,
		create("UIListLayout")({
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, Medidas.separacion),
		}),
	} :: any
	for orden, categoria in config.categorias do
		local hijos: { any } = {
			texto({ LayoutOrder = 0, Size = UDim2.new(0, 120, 1, 0), Text = NOMBRES[categoria] }),
		}
		for i, prenda in config.guardarropa[categoria] do
			table.insert(
				hijos,
				boton({
					LayoutOrder = i,
					Size = UDim2.new(0, 100, 1, 0),
					Text = `Prenda {i}`,
					BackgroundColor3 = function()
						local estado = fuente()
						return if estado and estado.outfit[categoria] == prenda then ELEGIDO else BOTON
					end,
					Activated = function()
						vestirRemoto:FireServer(categoria, prenda)
					end,
				})
			)
		end
		table.insert(
			hijos,
			boton({
				LayoutOrder = 100,
				Size = UDim2.new(0, 80, 1, 0),
				Text = "Quitar",
				Activated = function()
					vestirRemoto:FireServer(categoria, nil)
				end,
			})
		)
		table.insert(guardarropa, fila(orden, hijos))
	end

	local estrellas: { any } = {}
	for n = 1, 5 do
		table.insert(
			estrellas,
			boton({
				LayoutOrder = n,
				Size = UDim2.fromOffset(64, 64),
				Text = `★\n{n}`,
				BackgroundColor3 = function()
					local estado = fuente()
					return if estado and estado.miVoto and estado.miVoto >= n then ELEGIDO else BOTON
				end,
				Activated = function()
					local estado = fuente()
					-- Se manda a quién se califica, para que un clic tardío no caiga en el siguiente.
					if estado and estado.enPasarela then
						calificarRemoto:FireServer(estado.enPasarela, n)
					end
				end,
			})
		)
	end
	local calificacion = fila(1, estrellas) :: Frame

	return create("ScreenGui")({
		Name = "Desfile",
		ResetOnSpawn = false,
		create("Frame")({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.02),
			Size = UDim2.new(0.6, 0, 0, Medidas.encabezado),
			BackgroundColor3 = FONDO,
			BackgroundTransparency = 0.15,
			create("UICorner")({}),
			texto({
				Position = UDim2.fromScale(0.02, 0.08),
				Size = UDim2.fromScale(0.96, 0.5),
				Text = titulo,
			}),
			texto({
				Position = UDim2.fromScale(0.02, 0.6),
				Size = UDim2.fromScale(0.96, 0.32),
				Text = function()
					return if fase() == "" or fase() == "Espera" then "" else `{reloj()} s`
				end,
			}),
		}),
		create("Frame")(guardarropa),
		create("Frame")({
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.95),
			Size = UDim2.fromOffset(360, 64),
			BackgroundTransparency = 1,
			Visible = function()
				local estado = fuente()
				return fase() == "Pasarela" and estado.enPasarela ~= yo
			end,
			calificacion,
		}),
		texto({
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.45),
			Size = UDim2.fromOffset(420, 160),
			BackgroundColor3 = FONDO,
			BackgroundTransparency = 0.15,
			Visible = function()
				return fase() == "Resultados"
			end,
			Text = function()
				local estado = fuente()
				if not estado or not estado.podio or #estado.podio == 0 then
					return "Sin ganador"
				end
				local lineas = {}
				for _, puesto in estado.podio do
					table.insert(
						lineas,
						string.format("%d.º  %s  ★ %.1f", puesto.lugar, puesto.nombre, puesto.promedio)
					)
				end
				return table.concat(lineas, "\n")
			end,
		}),
	})
end

return Interfaz
