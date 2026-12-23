--!strict
-- Assertion helper with a message, so a failure says what was being checked.
return function(condition: any, message: string?)
	if not condition then
		error(message or "check failed", 2)
	end
end
