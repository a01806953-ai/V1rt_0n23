--!strict
-- El código que solo corre en Roblox no se puede ejecutar aquí; al menos debe compilar.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local check = require("../check")

local function archivos(carpeta: string, lista: { string })
	for _, nombre in fs.readDir(carpeta) do
		local ruta = `{carpeta}/{nombre}`
		if fs.isDir(ruta) then
			archivos(ruta, lista)
		elseif string.match(nombre, "%.luau$") then
			table.insert(lista, ruta)
		end
	end
	return lista
end

-- Se lee al cargar el archivo: en Lune leer suspende, y el corredor no lo permite dentro de una prueba.
local fuentes: { [string]: string } = {}
for _, ruta in archivos("src", {}) do
	fuentes[ruta] = fs.readFile(ruta)
end

return {
	{
		name = "todo src compila",
		run = function()
			check(next(fuentes) ~= nil, "no se encontró ningún archivo")
			for ruta, fuente in fuentes do
				local ok, err = pcall(luau.compile, fuente)
				check(ok, `{ruta}: {tostring(err)}`)
			end
		end,
	},
}
