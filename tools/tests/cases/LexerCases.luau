--!strict
-- Function spans when a statement `if` follows a type annotation that ends in `?` or `>`.
local Harness = require("../Harness")
local Lexer = require("../../lib/Lexer")

local test, expectEqual = Harness.test, Harness.expectEqual

-- Describes the functions of a source as `first-last` line pairs, in the order they close.
local function spansOf(lines: { string }): string
	local spans = {}
	for _, span in Lexer.functionSpans(table.concat(lines, "\n")) do
		table.insert(spans, `{span.first}-{span.last}`)
	end
	return table.concat(spans, " ")
end

test("a statement `if` after an optional return type stays inside its function", function()
	local spans = spansOf({
		"local function clamp(a: number): number?",
		"\tif a < 0 then",
		"\t\treturn nil",
		"\tend",
		"\treturn a",
		"end",
	})
	expectEqual(spans, "1-6", "spans")
end)

test("a statement `if` after an optional local or cast stays inside its function", function()
	local spans = spansOf({
		"local function pick(a: unknown): string?",
		"\tlocal best: string?",
		"\tif a then",
		'\t\tbest = "a"',
		"\tend",
		"\tlocal count = a :: number?",
		"\tif count then",
		"\t\tprint(count)",
		"\tend",
		"\treturn best",
		"end",
	})
	expectEqual(spans, "1-11", "spans")
end)

test("a statement `if` on the line after a generic type stays inside its function", function()
	local spans = spansOf({
		"local function first<T>(items: { T }): Array<T>",
		"\tif #items == 0 then",
		"\t\treturn {}",
		"\tend",
		"\tlocal seen: Map<string, number>",
		"\tif seen then",
		"\t\tprint(seen)",
		"\tend",
		"\tlocal step = #items > if seen then 1 else 2",
		"\treturn items, step",
		"end",
	})
	expectEqual(spans, "1-11", "spans")
end)

test("an optional return type in a nested function does not close the outer one early", function()
	local spans = spansOf({
		"local function outer(a: number)",
		"\tlocal function inner(b: number): number?",
		"\t\tif b < 0 then",
		"\t\t\treturn nil",
		"\t\tend",
		"\t\treturn b",
		"\tend",
		"\tinner(a)",
		"\treturn a",
		"end",
	})
	expectEqual(spans, "2-7 1-10", "spans")
end)

return {}
