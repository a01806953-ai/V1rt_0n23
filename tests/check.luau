--!strict
return function(condicion: any, mensaje: string?)
	if not condicion then
		error(mensaje or "la comprobación falló", 2)
	end
end
